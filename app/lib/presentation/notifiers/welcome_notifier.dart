import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/presentation_providers.dart';
import 'agents_notifier.dart';
import 'settings_notifier.dart';
import 'states/welcome_state.dart';

final welcomeNotifierProvider = NotifierProvider<WelcomeNotifier, WelcomeState>(
  WelcomeNotifier.new,
);

/// The first-run walkthrough, one step at a time: welcome, connect the
/// agents, allow notifications, how to read it, last choices. Connecting
/// goes through the agents notifier.
class WelcomeNotifier extends Notifier<WelcomeState> {
  @override
  WelcomeState build() => const WelcomeState();

  void start() => state = const WelcomeState(showing: true);

  void next() {
    final steps = WelcomeStep.values;
    final i = steps.indexOf(state.step);
    if (i < steps.length - 1) state = state.copyWith(step: steps[i + 1]);
  }

  void back() {
    final i = WelcomeStep.values.indexOf(state.step);
    if (i > 0) state = state.copyWith(step: WelcomeStep.values[i - 1]);
  }

  Future<void> connect() async {
    await ref.read(agentsNotifierProvider.notifier).connectAll();
    state = state.copyWith(connected: true);
  }

  /// Asks macOS, then moves on when it said yes; on a no, the step stays to
  /// say where to turn them on.
  Future<void> allowNotifications() async {
    bool allowed;
    try {
      allowed = await ref.read(systemNotificationsProvider).requestPermission();
    } catch (_) {
      allowed = false;
    }
    state = state.copyWith(notificationsAllowed: allowed);
    if (allowed) next();
  }

  Future<void> sendTest() async {
    final sent = await ref
        .read(settingsNotifierProvider.notifier)
        .armTestWarning();
    state = state.copyWith(testSent: sent);
  }

  void finish() => state = const WelcomeState();
}
