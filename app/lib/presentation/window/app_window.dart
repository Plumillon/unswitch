import 'package:flutter/services.dart';

/// The app's single window, hidden until asked for (macos/Runner).
class AppWindow {
  static const MethodChannel _channel = MethodChannel('unswitch/window');

  const AppWindow();

  Future<void> show() => _channel.invokeMethod<void>('show');

  Future<void> hide() => _channel.invokeMethod<void>('hide');
}
