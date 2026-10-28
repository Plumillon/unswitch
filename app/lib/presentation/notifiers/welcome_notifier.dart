import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/presentation_providers.dart';
import 'settings_notifier.dart';
import 'states/welcome_state.dart';

final welcomeNotifierProvider = NotifierProvider<WelcomeNotifier, WelcomeState>(
  WelcomeNotifier.new,
);

/// The first-run walkthrough: connect the agents, allow notifications, send
/// a test warning. Connecting goes through the agents notifier.
class WelcomeNotifier extends Notifier<WelcomeState> {
  @override
  WelcomeState build() => const WelcomeState();

  void start() => state = state.copyWith(showing: true);

  Future<void> allowNotifications() async {
    bool allowed;
    try {
      allowed = await ref.read(systemNotificationsProvider).requestPermission();
    } catch (_) {
      allowed = false;
    }
    state = state.copyWith(notificationsAllowed: allowed);
  }

  Future<void> sendTest() async {
    final sent = await ref
        .read(settingsNotifierProvider.notifier)
        .armTestWarning();
    state = state.copyWith(testSent: sent);
  }

  void finish() => state = const WelcomeState();
}
