import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'states/settings_state.dart';

final settingsNotifierProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    ref
        .watch(getLaunchAtLoginUseCaseProvider)
        .execute(param: null)
        .then((enabled) => state = state.copyWith(launchAtLogin: enabled))
        .catchError((_) => state);
    ref
        .watch(getLoadSettingsUseCaseProvider)
        .execute(param: null)
        .then((load) => state = state.copyWith(load: load))
        .catchError((_) => state);
    ref
        .watch(getWarningAgentsUseCaseProvider)
        .execute(param: null)
        .then((agents) => state = state.copyWith(warningAgents: agents))
        .catchError((_) => state);
    return const SettingsState();
  }

  Future<void> toggleLaunchAtLogin() async {
    final current = state.launchAtLogin;
    if (current == null) return;
    try {
      final enabled = await ref
          .read(setLaunchAtLoginUseCaseProvider)
          .execute(param: !current);
      state = state.copyWith(launchAtLogin: enabled);
    } catch (_) {
      // The system refused: the checkbox keeps showing the real state.
    }
  }

  /// Asks for a one-time test warning on the next prompt.
  Future<bool> armTestWarning() async {
    try {
      await ref.read(armTestWarningUseCaseProvider).execute(param: null);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Turns the daily fatigue question on or off, saved at once. False when
  /// it could not be saved.
  Future<bool> setFatigueCheckIn(bool on) async {
    final load = state.load;
    if (load == null) return false;
    return saveLoadSettings(load.copyWith(fatigueCheckIn: on));
  }

  /// Returns false, and changes nothing, when [settings] are not valid.
  Future<bool> saveLoadSettings(LoadSettingsEntity settings) async {
    try {
      final saved = await ref
          .read(saveLoadSettingsUseCaseProvider)
          .execute(param: settings);
      if (saved) state = state.copyWith(load: settings);
      return saved;
    } catch (_) {
      return false;
    }
  }
}
