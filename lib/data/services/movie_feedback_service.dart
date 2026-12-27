import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';

class MovieFeedbackService {
  MovieFeedbackService._();

  static Future<void> _favoriteQueue = Future<void>.value();
  static const _resolutionChannel = MethodChannel('moviehub/resolutions');

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
  ));

  static Future<void> sendReport({
    required String movieId,
    required String type,
    String detail = '',
  }) async {
    final result = await _dio.post('/reports', data: {
      'movieId': movieId,
      'type': type,
      'detail': detail.trim(),
    });
    final id = result.data['id'] as String?;
    final receipt = result.data['receipt'] as String?;
    if (id != null && receipt != null) {
      await _resolutionChannel.invokeMethod<void>(
          'registerReceipt', {'id': id, 'receipt': receipt});
      try {
        await MovieReminderService.instance.requestReportNotificationPermission();
      } catch (_) { /* Report remains submitted even when prompts are unavailable. */ }
    }
  }

  static Future<void> syncFavorites(List<String> movieIds) async {
    final snapshot = List<String>.of(movieIds);
    final work = _favoriteQueue.then((_) => _sendFavorites(snapshot));
    _favoriteQueue = work.catchError((Object _) {});
    return work;
  }

  static Future<void> _sendFavorites(List<String> movieIds) async {
    final id = await installationId();
    await _dio.post('/reports/likes', data: {
      'installationId': id,
      'movieIds': movieIds,
    });
  }

  static Future<String> installationId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('moviehub_installation_id');
    if (id == null) {
      final random = Random.secure();
      id = base64UrlEncode(List<int>.generate(24, (_) => random.nextInt(256)))
          .replaceAll('=', '');
      await prefs.setString('moviehub_installation_id', id);
    }
    return id;
  }
}
