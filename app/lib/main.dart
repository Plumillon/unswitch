import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/formatters/menu_formatter.dart';
import 'presentation/formatters/notification_formatter.dart';
import 'core/di/presentation_providers.dart';
import 'presentation/notifiers/shown_warnings_notifier.dart';
import 'presentation/notifiers/agents_notifier.dart';
import 'presentation/notifiers/app_tab_notifier.dart';
import 'presentation/notifiers/attention_notifier.dart';
import 'presentation/notifiers/settings_notifier.dart';
import 'presentation/notifiers/welcome_notifier.dart';
import 'presentation/notifiers/window_mode_notifier.dart';
import 'presentation/ui/glance_view.dart';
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

  /// The full window: the onboarding while setup is not done, else [tab].
  void showWindow([AppTab tab = AppTab.now]) {
    if (!container.read(welcomeNotifierProvider).showing) {
      container.read(appTabNotifierProvider.notifier).show(tab);
    }
    container.read(windowModeNotifierProvider.notifier).show(WindowMode.full);
    const AppWindow().show();
  }

  void glance() {
    // During onboarding the glyph brings the onboarding back, not the panel.
    if (container.read(welcomeNotifierProvider).showing) return showWindow();
    container.read(windowModeNotifierProvider.notifier).show(WindowMode.glance);
    const AppWindow().toggleGlance(GlanceView.size);
  }

  const AppWindow().onReopen(showWindow);

  // The menu and the panel never show together.
  void closeGlance() {
    if (container.read(windowModeNotifierProvider) == WindowMode.glance) {
      const AppWindow().hide();
    }
  }

  final tray = TrayView.create(onClick: glance, onRightClick: closeGlance);
  if (tray != null) {
    void open(AppTab tab) => showWindow(tab);

    void onAction(MenuAction action) => switch (action) {
      MenuAction.toggleLaunchAtLogin =>
        container.read(settingsNotifierProvider.notifier).toggleLaunchAtLogin(),
      MenuAction.openDashboard => open(AppTab.now),
      MenuAction.openHistory => open(AppTab.history),
      MenuAction.openSettings => open(AppTab.settings),
      MenuAction.openFeedback => open(AppTab.feedback),
    };
    void render() => tray.render(
      formatter.format(
        container.read(attentionNotifierProvider),
        container.read(settingsNotifierProvider),
      ),
      onAction: onAction,
    );
    // Development: `UNSWITCH_OPEN=history`, `=settings`, `=welcome` or `=glance`
    // opens the window at launch.
    switch (Platform.environment['UNSWITCH_OPEN']) {
      case 'now':
        open(AppTab.now);
      case 'history':
        open(AppTab.history);
      case 'settings':
        open(AppTab.settings);
      case 'feedback':
        open(AppTab.feedback);
      case 'glance':
        // After the glyph is placed in the menu bar.
        Future.delayed(const Duration(seconds: 1), glance);
      case 'welcome':
        container.read(welcomeNotifierProvider.notifier).start();
        const AppWindow().show();
    }
    // Each warning also shows as a macOS notification, so it cannot be
    // missed (unless turned off in Settings).
    final notifications = container.read(systemNotificationsProvider);
    // First launch: nothing connected and nothing recorded yet, so open the
    // walkthrough, which asks for notifications in its own step. Afterwards
    // the app keeps existing connections current by itself (new profiles,
    // its own path).
    final agents = container.read(agentsNotifierProvider.notifier);
    agents.needsSetup().then((needed) {
      if (needed) {
        container.read(welcomeNotifierProvider.notifier).start();
        const AppWindow().show();
      } else {
        notifications.requestPermission();
      }
    });
    container.listen(shownWarningsNotifierProvider, (_, warning) {
      if (warning == null) return;
      final settings = container.read(settingsNotifierProvider).load;
      if (settings != null && !settings.systemNotifications) return;
      const format = NotificationFormatter();
      notifications.show(
        title: format.title(warning.kind),
        body: format.body(
          warning.kind,
          container.read(attentionNotifierProvider).load,
        ),
      );
    });
    container.listen(attentionNotifierProvider, (_, _) => render());
    container.listen(settingsNotifierProvider, (_, _) => render());
    render();
  }

  runApp(
    UncontrolledProviderScope(container: container, child: const AppShell()),
  );
}
