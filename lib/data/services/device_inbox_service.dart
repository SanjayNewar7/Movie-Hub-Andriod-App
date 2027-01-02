import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers this anonymous installation and configures native background checks.
class DeviceInboxService {
  DeviceInboxService._();
  static final instance = DeviceInboxService._();
  static const _channel = MethodChannel('moviehub/inbox');
  static const _tokenKey =
      kReleaseMode ? 'moviehub_inbox_token' : 'moviehub_inbox_token_preview';
  final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));
  Future<void>? _pending;
  DateTime? _lastSync;

  Future<void> initialize() {
    if (_lastSync != null &&
        DateTime.now().difference(_lastSync!) < const Duration(hours: 6)) {
      return Future<void>.value();
    }
    return _pending ??= _register().whenComplete(() => _pending = null);
  }

  Future<void> _register() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final prefs = await SharedPreferences.getInstance();
    final id = await MovieFeedbackService.installationId();
    final previousToken = prefs.getString(_tokenKey);
    try {
      if (previousToken != null) {
        await _channel.invokeMethod<void>('configure', {
          'installationId': id,
          'token': previousToken,
          'apiBaseUrl': ApiEndpoints.baseUrl
        });
      }
      final version =
          await _channel.invokeMapMethod<String, dynamic>('version');
      final response = await _dio.post('/inbox/register', data: {
        'installationId': id,
        'token': previousToken,
        'versionName': version?['versionName'],
        'buildNumber': version?['buildNumber'],
        'distribution': version?['distribution'],
      });
      final result = Map<String, dynamic>.from(response.data as Map);
      final token = result['token'] as String? ?? previousToken;
      if (token == null) return;
      await prefs.setString(_tokenKey, token);
      await _channel.invokeMethod<void>('configure', {
        'installationId': id,
        'token': token,
        'apiBaseUrl': ApiEndpoints.baseUrl
      });
      _lastSync = DateTime.now();
    } catch (error) {
      debugPrint('Device inbox registration will retry later: $error');
    }
  }
}
