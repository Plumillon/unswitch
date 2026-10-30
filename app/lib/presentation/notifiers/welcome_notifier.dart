import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/presentation_providers.dart';
import 'agents_notifier.dart';
import 'settings_notifier.dart';
import 'states/welcome_state.dart';

final welcomeNotifierProvider = NotifierProvider<WelcomeNotifier, WelcomeState>(
  WelcomeNotifier.new,
);

/// The first-run screen: one click connects every agent and asks for
/// notifications; a test warning is optional. Connecting goes through the
/// agents notifier.
class WelcomeNotifier extends Notifier<WelcomeState> {
  @override
  WelcomeState build() => const WelcomeState();

  void start() => state = state.copyWith(showing: true);

  /// Connects everything found, then asks macOS for notifications. Its
  /// answer can wait on the person: the explanation does not.
  Future<void> setUp() async {
    await ref.read(agentsNotifierProvider.notifier).connectAll();
    state = state.copyWith(connected: true);
    await allowNotifications();
  }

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
