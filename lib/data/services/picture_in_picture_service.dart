import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PictureInPictureService {
  static const _channel = MethodChannel('moviehub/pip');
  static final active = ValueNotifier<bool>(false);
  static bool _initialized = false;
  static VoidCallback? onTogglePlayback;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void initialize() {
    if (_initialized || !_android) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'modeChanged') active.value = call.arguments == true;
      if (call.method == 'togglePlayback') onTogglePlayback?.call();
    });
  }

  static Future<bool> supported() async {
    if (!_android) return false;
    initialize();
    return await _channel.invokeMethod<bool>('supported') ?? false;
  }

  static Future<void> setPlaying(bool value) async {
    if (!_android) return;
    initialize();
    await _channel.invokeMethod<void>('setPlaying', value);
  }

  static Future<bool> enter() async {
    if (!_android) return false;
    initialize();
    return await _channel.invokeMethod<bool>('enter') ?? false;
  }

  static Future<void> setFullscreen(bool value) async {
    if (!_android) {
      await SystemChrome.setEnabledSystemUIMode(
          value ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
      return;
    }
    initialize();
    await _channel.invokeMethod<void>('setFullscreen', value);
  }
}
