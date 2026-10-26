import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/formatters/menu_formatter.dart';
import 'presentation/notifiers/attention_notifier.dart';
import 'presentation/notifiers/settings_notifier.dart';
import 'presentation/tray/tray_view.dart';

/// Menu-bar only: the window loads, to start the engine, but is never shown
/// (see macos/Runner/AppDelegate.swift).
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // DI: the root container, shared with the widget tree below.
  final container = ProviderContainer();

  const formatter = MenuFormatter();
  final tray = TrayView.create();
  if (tray != null) {
    void onAction(MenuAction action) => switch (action) {
      MenuAction.toggleLaunchAtLogin =>
        container.read(settingsNotifierProvider.notifier).toggleLaunchAtLogin(),
    };
    void render() => tray.render(
      formatter.format(
        container.read(attentionNotifierProvider),
        container.read(settingsNotifierProvider),
      ),
      onAction: onAction,
    );
    container.listen(attentionNotifierProvider, (_, _) => render());
    container.listen(settingsNotifierProvider, (_, _) => render());
    render();
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SizedBox.shrink(),
    ),
  );
}
