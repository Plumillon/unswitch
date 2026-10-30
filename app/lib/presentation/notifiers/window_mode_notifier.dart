import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The full window (tabs), or the small panel under the menu-bar glyph.
enum WindowMode { full, glance }

final windowModeNotifierProvider =
    NotifierProvider<WindowModeNotifier, WindowMode>(WindowModeNotifier.new);

/// Set before the window is shown, so it opens with the right content.
class WindowModeNotifier extends Notifier<WindowMode> {
  @override
  WindowMode build() => WindowMode.full;

  void show(WindowMode mode) => state = mode;
}
