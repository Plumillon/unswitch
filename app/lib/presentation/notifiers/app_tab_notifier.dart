import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTab { now, history, settings, feedback }

final appTabNotifierProvider = NotifierProvider<AppTabNotifier, AppTab>(
  AppTabNotifier.new,
);

/// Which tab the window shows; set by the menu before it opens the window.
class AppTabNotifier extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.now;

  void show(AppTab tab) => state = tab;
}

final fatigueRequestNotifierProvider =
    NotifierProvider<FatigueRequestNotifier, bool>(FatigueRequestNotifier.new);

/// Set when "Record fatigue…" opens the window: the History tab then opens
/// the fatigue dialog once.
class FatigueRequestNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void done() => state = false;
}
