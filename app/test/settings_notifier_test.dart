import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/notifiers/settings_notifier.dart';
import 'package:unswitch_core/unswitch_core.dart';

class _SilentLogger implements Logger {
  @override
  void info(String message) {}
  @override
  void error(Object error, [StackTrace? stackTrace]) {}
}

class _FakeLoginItems implements LoginItemRepository {
  @override
  bool isSupported = true;
  @override
  bool isEnabled = false;
  bool refuse = false;

  @override
  bool setEnabled(bool enabled) {
    if (!refuse) isEnabled = enabled;
    return !refuse;
  }
}

void main() {
  late _FakeLoginItems items;
  late ProviderContainer container;

  setUp(() {
    items = _FakeLoginItems();
    container = ProviderContainer.test(
      overrides: [
        getLaunchAtLoginUseCaseProvider.overrideWithValue(
          GetLaunchAtLoginUseCase(_SilentLogger(), items),
        ),
        setLaunchAtLoginUseCaseProvider.overrideWithValue(
          SetLaunchAtLoginUseCase(_SilentLogger(), items),
        ),
      ],
    );
    container.listen(settingsNotifierProvider, (_, _) {});
  });

  test('toggles and shows the real state', () async {
    await pumpEventQueue();
    expect(container.read(settingsNotifierProvider).launchAtLogin, isFalse);

    await container
        .read(settingsNotifierProvider.notifier)
        .toggleLaunchAtLogin();
    expect(container.read(settingsNotifierProvider).launchAtLogin, isTrue);
    expect(items.isEnabled, isTrue);
  });

  test('a refusal leaves the checkbox as the system has it', () async {
    await pumpEventQueue();
    items.refuse = true;
    await container
        .read(settingsNotifierProvider.notifier)
        .toggleLaunchAtLogin();
    expect(container.read(settingsNotifierProvider).launchAtLogin, isFalse);
  });

  test('unsupported: no setting at all', () async {
    items.isSupported = false;
    container.invalidate(settingsNotifierProvider);
    container.read(settingsNotifierProvider);
    await pumpEventQueue();
    expect(container.read(settingsNotifierProvider).launchAtLogin, isNull);
  });
}
