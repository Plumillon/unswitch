import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../notifiers/app_tab_notifier.dart';
import '../notifiers/welcome_notifier.dart';
import '../notifiers/window_mode_notifier.dart';
import 'feedback_view.dart';
import 'fitted_page.dart';
import 'glance_view.dart';
import 'history_view.dart';
import 'now_view.dart';
import 'palette.dart';
import 'settings_view.dart';
import 'welcome_view.dart';

/// The app's one window: the last hour and the history, side by side;
/// settings and feedback behind them. Or the walkthrough on first launch.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  ThemeData _theme(UnswitchPalette palette, Brightness brightness) => ThemeData(
    brightness: brightness,
    fontFamily: 'Manrope',
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      surface: palette.surface,
      onSurface: palette.ink,
    ),
    scaffoldBackgroundColor: palette.page,
    dividerColor: palette.gridline,
    useMaterial3: true,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          : const Scaffold(body: _Window()),
    );
  }
}

class _Window extends ConsumerWidget {
  const _Window();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(appTabNotifierProvider);
    return Column(
      children: [
        _TopBar(tab: tab),
        Expanded(
          // The top bar's height: each page fits the window to itself.
          child: FitChrome(
            height: 50,
            child: switch (tab) {
              AppTab.now => const NowView(),
              AppTab.history => const HistoryView(),
              AppTab.settings => const SettingsView(),
              AppTab.feedback => const FeedbackView(),
            },
          ),
        ),
      ],
    );
  }
}

/// Last hour and History as a switch, Settings behind the gear; Settings and
/// Feedback lead back.
class _TopBar extends ConsumerWidget {
  final AppTab tab;

  const _TopBar({required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = UnswitchPalette.of(context);
    final tabs = ref.read(appTabNotifierProvider.notifier);
    final main = tab == AppTab.now || tab == AppTab.history;
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: palette.bar,
        border: Border(bottom: BorderSide(color: palette.gridline)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: main
                ? null
                : TextButton.icon(
                    key: const ValueKey('window-back'),
                    onPressed: () => tabs.show(AppTab.now),
                    icon: Icon(Icons.chevron_left, color: palette.ink),
                    label: Text(
                      'Back',
                      style: unswitchText(13, weight: 600, color: palette.ink),
                    ),
                  ),
          ),
          Expanded(
            child: Center(
              child: main
                  ? Segmented<AppTab>(
                      key: const ValueKey('window-tabs'),
                      value: tab,
                      options: const [
                        (AppTab.now, 'Last hour'),
                        (AppTab.history, 'History'),
                      ],
                      onChanged: tabs.show,
                    )
                  : Text(
                      tab == AppTab.settings ? 'Settings' : 'Send feedback',
                      style: unswitchText(13, weight: 600, color: palette.ink),
                    ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Align(
              alignment: Alignment.centerRight,
              child: main
                  ? IconButton(
                      key: const ValueKey('window-settings'),
                      tooltip: 'Settings',
                      onPressed: () => tabs.show(AppTab.settings),
                      icon: Icon(
                        Icons.settings_outlined,
                        size: 19,
                        color: palette.secondaryInk,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Two or three choices side by side, the current one raised.
class Segmented<T> extends StatelessWidget {
  final T value;
  final List<(T, String)> options;
  final void Function(T) onChanged;

  const Segmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = UnswitchPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.segment,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (option, label) in options)
            Semantics(
              selected: option == value,
              button: true,
              child: InkWell(
                key: ValueKey('segment-$label'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => onChanged(option),
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 84,
                    minHeight: 30,
                  ),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: option == value ? palette.surface : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    label,
                    style: unswitchText(
                      13,
                      weight: option == value ? 600 : 400,
                      color: option == value
                          ? palette.ink
                          : palette.secondaryInk,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
