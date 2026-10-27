import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTab { history, settings }

final appTabNotifierProvider = NotifierProvider<AppTabNotifier, AppTab>(
  AppTabNotifier.new,
);

/// Which tab the window shows; set by the menu before it opens the window.
class AppTabNotifier extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.history;

  void show(AppTab tab) => state = tab;
}
