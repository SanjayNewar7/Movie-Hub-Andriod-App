import 'package:flutter/services.dart';
import 'package:movie_hub/data/services/movie_reminder_service.dart';

class ResolutionNotificationService {
  ResolutionNotificationService._();
  static const _channel = MethodChannel('moviehub/resolutions');
  static const _inboxChannel = MethodChannel('moviehub/inbox');

  static Future<void> initialize() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'resolvedMovie' && call.arguments is String) {
        MovieReminderService.instance
            .openReportedMovie(call.arguments as String);
      }
    });
    _inboxChannel.setMethodCallHandler((call) async {
      if (call.method == 'openAction' && call.arguments is String) {
        MovieReminderService.instance.openInboxAction(call.arguments as String);
      }
    });
    final initial = await _channel.invokeMethod<String>('initialMovie');
    if (initial != null && initial.isNotEmpty) {
      MovieReminderService.instance.openReportedMovie(initial);
    }
    final inboxAction = await _inboxChannel.invokeMethod<String>('initialAction');
    if (inboxAction != null && inboxAction.isNotEmpty) {
      MovieReminderService.instance.openInboxAction(inboxAction);
    }
  }
}
