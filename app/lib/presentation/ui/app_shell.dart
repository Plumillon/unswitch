import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/app_tab_notifier.dart';
import '../notifiers/welcome_notifier.dart';
import '../notifiers/window_mode_notifier.dart';
import 'feedback_view.dart';
import 'glance_view.dart';
import 'history_view.dart';
import 'now_view.dart';
import 'palette.dart';
import 'settings_view.dart';
import 'welcome_view.dart';

/// The app's one window: Now, History and Settings, or the walkthrough on
/// first launch.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  ThemeData _theme(UnswitchPalette palette, Brightness brightness) => ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.levels.values.elementAt(1),
      brightness: brightness,
      surface: palette.surface,
    ),
    scaffoldBackgroundColor: palette.page,
    useMaterial3: true,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(appTabNotifierProvider);
    final welcome = ref.watch(welcomeNotifierProvider).showing;
    final glance = ref.watch(windowModeNotifierProvider) == WindowMode.glance;
    return MaterialApp(
      title: 'Unswitch',
      debugShowCheckedModeBanner: false,
      theme: _theme(UnswitchPalette.light, Brightness.light),
      darkTheme: _theme(UnswitchPalette.dark, Brightness.dark),
      home: glance
          ? const Scaffold(body: GlanceView())
          : welcome
          ? const Scaffold(body: WelcomeView())
          : DefaultTabController(
              key: ValueKey(tab),
              length: AppTab.values.length,
              initialIndex: tab.index,
              child: Scaffold(
                appBar: AppBar(
                  toolbarHeight: 0,
                  bottom: const TabBar(
                    tabs: [
                      Tab(text: 'Now'),
                      Tab(text: 'History'),
                      Tab(text: 'Settings'),
                      Tab(text: 'Feedback'),
                    ],
                  ),
                ),
                body: const TabBarView(
                  children: [
                    NowView(),
                    HistoryView(),
                    SettingsView(),
                    FeedbackView(),
                  ],
                ),
              ),
            ),
    );
  }
}
