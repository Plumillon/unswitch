import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'presentation/formatters/menu_formatter.dart';
import 'presentation/notifiers/attention_notifier.dart';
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
    container.listen(
      attentionNotifierProvider,
      (_, state) => tray.render(formatter.format(state)),
      fireImmediately: true,
    );
  }

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SizedBox.shrink(),
    ),
  );
}
