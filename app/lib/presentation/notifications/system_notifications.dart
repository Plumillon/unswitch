import 'package:flutter/services.dart';

/// macOS notifications, through the app's own bridge (macos/Runner).
class SystemNotifications {
  static const MethodChannel _channel = MethodChannel('unswitch/notifications');

  const SystemNotifications();

  /// Asks macOS once; later calls return the person's answer.
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  Future<bool> show({required String title, required String body}) async =>
      await _channel.invokeMethod<bool>('show', {
        'title': title,
        'body': body,
      }) ??
      false;
}
