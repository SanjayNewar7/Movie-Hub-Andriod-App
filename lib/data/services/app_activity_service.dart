import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Anonymous, foreground-only usage. One aggregate record per install per UTC day.
class AppActivityService {
  AppActivityService._();
  static final instance = AppActivityService._();
  static const _queueKey = 'moviehub_activity_queue';
  final _dio = Dio(BaseOptions(
      baseUrl: ApiEndpoints.baseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8)));
  Timer? _timer;
  DateTime? _foregroundAt;
  bool _sending = false;
  Future<void> _queueWrite = Future<void>.value();

  String _eventId() {
    final random = Random.secure();
    return base64UrlEncode(List.generate(24, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }

  void resume() {
    if (_foregroundAt != null) return;
    _foregroundAt = DateTime.now();
    _timer =
        Timer.periodic(const Duration(seconds: 60), (_) => unawaited(flush()));
    unawaited(_drain());
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    unawaited(flush());
  }

  Future<void> flush() async {
    final started = _foregroundAt;
    _foregroundAt = _timer == null ? null : DateTime.now();
    if (started == null) return;
    final elapsed = DateTime.now().difference(started).inSeconds.clamp(0, 120);
    if (elapsed > 0) await _enqueue({'event': 'heartbeat', 'seconds': elapsed});
  }

  Future<void> watchStarted(String movieId) async {
    await _enqueue({'event': 'watch', 'movieId': movieId});
  }

  Future<void> _enqueue(Map<String, dynamic> event) async {
    final work = _queueWrite.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      final pending = prefs.getStringList(_queueKey) ?? <String>[];
      pending.add(jsonEncode({
        ...event,
        'eventId': _eventId(),
        'installationId': await MovieFeedbackService.installationId()
      }));
      await prefs.setStringList(
          _queueKey,
          pending
              .skip((pending.length - 120).clamp(0, pending.length))
              .toList());
      await _drain();
    });
    _queueWrite =
        work.then<void>((_) {}, onError: (Object error, StackTrace stack) {
      debugPrint('Could not queue activity: $error');
    });
    await _queueWrite;
  }

  Future<void> _drain() async {
    if (_sending) return;
    _sending = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      var pending = prefs.getStringList(_queueKey) ?? <String>[];
      while (pending.isNotEmpty) {
        await _dio.post('/analytics', data: jsonDecode(pending.first));
        pending = prefs.getStringList(_queueKey) ?? <String>[];
        if (pending.isNotEmpty) pending.removeAt(0);
        await prefs.setStringList(_queueKey, pending);
      }
    } catch (_) {/* Retry on next foreground interval. */} finally {
      _sending = false;
    }
  }
}
