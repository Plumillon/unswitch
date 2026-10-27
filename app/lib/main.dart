import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/formatters/menu_formatter.dart';
import 'presentation/notifiers/agents_notifier.dart';
import 'presentation/notifiers/app_tab_notifier.dart';
import 'presentation/notifiers/attention_notifier.dart';
import 'presentation/notifiers/settings_notifier.dart';
import 'presentation/tray/tray_view.dart';
import 'presentation/ui/app_shell.dart';
import 'presentation/window/app_window.dart';

/// Menu-bar app: the window loads hidden (macos/Runner/AppDelegate.swift) and
/// opens from the menu, on History or Settings.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // DI: the root container, shared with the widget tree below.
  final container = ProviderContainer();

  const formatter = MenuFormatter();
  final tray = TrayView.create();
  if (tray != null) {
    void open(AppTab tab) {
      container.read(appTabNotifierProvider.notifier).show(tab);
      const AppWindow().show();
    }

    void onAction(MenuAction action) => switch (action) {
      MenuAction.toggleLaunchAtLogin =>
        container.read(settingsNotifierProvider.notifier).toggleLaunchAtLogin(),
      MenuAction.openDashboard => open(AppTab.now),
      MenuAction.openHistory => open(AppTab.history),
      MenuAction.openSettings => open(AppTab.settings),
    };
    void render() => tray.render(
      formatter.format(
        container.read(attentionNotifierProvider),
        container.read(settingsNotifierProvider),
      ),
      onAction: onAction,
    );
    // Development: `UNSWITCH_OPEN=history` or `=settings` opens the window at launch.
    switch (Platform.environment['UNSWITCH_OPEN']) {
      case 'now':
        open(AppTab.now);
      case 'history':
        open(AppTab.history);
      case 'settings':
        open(AppTab.settings);
    }
    // First launch: nothing connected and nothing recorded yet, so open the
    // window where connecting is one click. Afterwards the app keeps existing
    // connections current by itself (new profiles, its own path).
    final agents = container.read(agentsNotifierProvider.notifier);
    agents.needsSetup().then((needed) {
      if (needed) open(AppTab.settings);
    });
    container.listen(attentionNotifierProvider, (_, _) => render());
    container.listen(settingsNotifierProvider, (_, _) => render());
    render();
  }

  runApp(
    UncontrolledProviderScope(container: container, child: const AppShell()),
  );
}
