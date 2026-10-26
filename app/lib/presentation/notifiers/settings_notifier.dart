import 'package:flutter_riverpod/flutter_riverpod.dart';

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
        .then((enabled) => state = SettingsState(launchAtLogin: enabled))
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
      state = SettingsState(launchAtLogin: enabled);
    } catch (_) {
      // The system refused: the checkbox keeps showing the real state.
    }
  }
}
