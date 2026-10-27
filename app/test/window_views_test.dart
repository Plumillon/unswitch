import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/ui/history_view.dart';
import 'package:unswitch_app/presentation/ui/settings_view.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

void main() {
  late FakeLoadSettingsRepository settings;

  Widget host(Widget child, {LoadHistoryEntity? history}) {
    settings = FakeLoadSettingsRepository();
    final logger = SilentLogger();
    return UncontrolledProviderScope(
      container: ProviderContainer(
        overrides: [
          getLoadSettingsUseCaseProvider.overrideWithValue(
            GetLoadSettingsUseCase(logger, settings),
          ),
          saveLoadSettingsUseCaseProvider.overrideWithValue(
            SaveLoadSettingsUseCase(logger, settings),
          ),
          getLaunchAtLoginUseCaseProvider.overrideWithValue(
            GetLaunchAtLoginUseCase(logger, FakeLoginItems()),
          ),
          getWarningAgentsUseCaseProvider.overrideWithValue(
            GetWarningAgentsUseCase(logger, FakeCapabilities(), FakeReplies()),
          ),
          if (history != null)
            buildLoadHistoryUseCaseProvider.overrideWithValue(
              FakeHistory(history),
            ),
        ],
      ),
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('history: the three figures, a legend and a table view', (
    tester,
  ) async {
    final history = LoadHistoryEntity([
      DailyLoadEntity(
        day: DateTime(2026, 10, 26),
        timeByLevel: const {
          LoadLevel.steady: Duration(hours: 2),
          LoadLevel.stretched: Duration(minutes: 30),
          LoadLevel.overloaded: Duration(minutes: 30),
        },
        longestOverloaded: const Duration(minutes: 20),
      ),
      DailyLoadEntity(
        day: DateTime(2026, 10, 27),
        timeByLevel: const {},
        longestOverloaded: Duration.zero,
      ),
    ]);
    await tester.pumpWidget(host(const HistoryView(), history: history));
    await tester.pumpAndSettle();

    expect(find.text('30 min'), findsOneWidget); // overloaded
    expect(find.text('17%'), findsOneWidget); // 30 min of 3 h
    expect(find.text('of 3 h active'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget); // longest stretch
    expect(find.text('Overloaded'), findsWidgets);

    await tester.tap(find.text('Show as table'));
    await tester.pumpAndSettle();
    expect(find.text('Mon 26 Oct'), findsOneWidget);
  });

  testWidgets('settings: an invalid rule is refused, a valid one saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const SettingsView()));
    await tester.pumpAndSettle();

    // Second field: overloaded from (30). Below stretched (6) is invalid.
    final overloaded = find.byType(TextField).at(1);
    await tester.enterText(overloaded, '5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Not saved'), findsOneWidget);
    expect(settings.saved, LoadSettingsEntity.studyDefaults);

    await tester.enterText(overloaded, '40');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Saved'), findsOneWidget);
    expect(settings.saved.overloadedSwitchesPerHour, 40);

    // Cursor cannot show a chat message: its checkbox is disabled.
    expect(
      find.text('Cannot show a message in its chat: menu bar only'),
      findsOneWidget,
    );
  });
}
