import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/formatters/menu_formatter.dart';
import 'package:unswitch_app/presentation/notifiers/states/attention_state.dart';
import 'package:unswitch_app/presentation/notifiers/states/settings_state.dart';
import 'package:unswitch_core/unswitch_core.dart';

LoadEntity load(
  LoadLevel level, {
  bool meaningful = true,
  Set<LoadSignal> signals = const {},
}) => LoadEntity(
  settings: LoadSettingsEntity.studyDefaults,
  level: level,
  signals: signals,
  isMeaningful: meaningful,
  observed: const Duration(minutes: 40),
  switches: 24,
  switchesPerHour: 36,
  openSessions: 3,
);

List<String> labels(MenuModel model) => [
  for (final line in model.lines) line.isSeparator ? '---' : line.label,
];

void main() {
  const formatter = MenuFormatter();

  test('the glyph is the gauge: its needle follows the level', () {
    TrayGlyph glyph(LoadEntity? l) =>
        formatter.format(AttentionState(load: l)).glyph;
    expect(glyph(null), TrayGlyph.early);
    expect(glyph(load(LoadLevel.steady, meaningful: false)), TrayGlyph.early);
    expect(glyph(load(LoadLevel.steady)), TrayGlyph.calm);
    expect(glyph(load(LoadLevel.stretched)), TrayGlyph.busy);
    expect(glyph(load(LoadLevel.overloaded)), TrayGlyph.overloaded);
  });

  test('the menu holds ways in, never a figure', () {
    final model = formatter.format(
      AttentionState(
        load: load(
          LoadLevel.overloaded,
          signals: {LoadSignal.fastSwitching, LoadSignal.veryFastSwitching},
        ),
      ),
      const SettingsState(launchAtLogin: true),
    );
    expect(labels(model), [
      'Open Unswitch',
      'History…',
      'Settings…',
      'Send feedback…',
      '---',
      'Open at login',
    ]);
    expect(model.lines.last.checked, isTrue);
  });

  test('no login line where the system does not support it', () {
    final model = formatter.format(const AttentionState());
    expect(labels(model), isNot(contains('Open at login')));
  });
}
