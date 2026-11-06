import 'package:flutter/services.dart';

/// The app's single window, hidden until asked for (macos/Runner).
class AppWindow {
  static const MethodChannel _channel = MethodChannel('unswitch/window');

  const AppWindow();

  Future<void> show() => _channel.invokeMethod<void>('show');

  /// Opens the window as a small panel under the menu-bar glyph, or closes
  /// it when it already is one.
  Future<void> toggleGlance(Size size) => _channel.invokeMethod<void>(
    'toggleGlance',
    {'width': size.width, 'height': size.height},
  );

  /// Gives the panel [height], its top edge staying under the glyph.
  Future<void> fitGlance(double height) =>
      _channel.invokeMethod<void>('fitGlance', {'height': height});

  /// Gives the full window a content [height], its top edge staying where it
  /// is, within the screen.
  Future<void> fitFull(double height) =>
      _channel.invokeMethod<void>('fitFull', {'height': height});

  /// [handler] runs when the person opens the app again while it runs.
  void onReopen(void Function() handler) =>
      _channel.setMethodCallHandler((call) async {
        if (call.method == 'reopened') handler();
      });

  Future<void> hide() => _channel.invokeMethod<void>('hide');
}
