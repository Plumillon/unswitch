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

  Future<void> hide() => _channel.invokeMethod<void>('hide');
}
