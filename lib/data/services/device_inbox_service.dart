import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:movie_hub/core/constants/api_endpoints.dart';
import 'package:movie_hub/data/services/movie_feedback_service.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers this anonymous installation and configures native background checks.
class DeviceInboxService {
  DeviceInboxService._();
  static final instance = DeviceInboxService._();
  static const _channel = MethodChannel('moviehub/inbox');
  static const _tokenKey = 'moviehub_inbox_token';
  static const _usernameKey = 'moviehub_inbox_username';
  static const _askedKey = 'moviehub_inbox_permission_asked';
  final ValueNotifier<String?> username = ValueNotifier<String?>(null);
  final Dio _dio = Dio(BaseOptions(
    baseUrl: ApiEndpoints.baseUrl,
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
  ));
  Future<void>? _pending;
  DateTime? _lastSync;

  Future<void> initialize() {
    if (_lastSync != null && DateTime.now().difference(_lastSync!) < const Duration(hours: 6)) {
      return Future<void>.value();
    }
    return _pending ??= _register().whenComplete(() => _pending = null);
  }

  Future<void> _register() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final prefs = await SharedPreferences.getInstance();
    final id = await MovieFeedbackService.installationId();
    final previousToken = prefs.getString(_tokenKey);
    username.value = prefs.getString(_usernameKey);
    try {
      if (previousToken != null) {
        await _channel.invokeMethod<void>('configure', {'installationId': id, 'token': previousToken});
      }
      final version = await _channel.invokeMapMethod<String, dynamic>('version');
      final response = await _dio.post('/inbox/register', data: {
        'installationId': id,
        'token': previousToken,
        'versionName': version?['versionName'],
        'buildNumber': version?['buildNumber'],
      });
      final result = Map<String, dynamic>.from(response.data as Map);
      final user = Map<String, dynamic>.from(result['user'] as Map);
      final token = result['token'] as String? ?? previousToken;
      if (token == null) return;
      final name = user['username'] as String;
      await prefs.setString(_tokenKey, token);
      await prefs.setString(_usernameKey, name);
      username.value = name;
      await _channel.invokeMethod<void>('configure', {'installationId': id, 'token': token});
      _lastSync = DateTime.now();
      if (!(prefs.getBool(_askedKey) ?? false)) {
        await prefs.setBool(_askedKey, true);
        await MovieReminderService.instance.requestReportNotificationPermission();
      }
    } catch (error) {
      debugPrint('Device inbox registration will retry later: $error');
    }
  }
}
