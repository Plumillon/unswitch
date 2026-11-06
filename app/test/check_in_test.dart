import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/notifiers/check_in_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/settings_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/states/settings_state.dart';
import 'package:unswitch_app/presentation/notifiers/today_notifier.dart';
import 'package:unswitch_app/presentation/ui/check_in_card.dart';
import 'package:unswitch_app/presentation/ui/fatigue_dialog.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

const MetricResultEntity<int> _none = MetricResultEntity.complete(0);

DailyReportEntity report({List<String> agents = const ['a'], int? fatigue}) =>
    DailyReportEntity(
      day: DateTime(2026, 11, 2),
      activeAgents: agents,
      activeTime: const Duration(hours: 5),
      switchesPerHour: const MetricResultEntity.complete(4),
      responseLatency: const MetricResultEntity.complete(null),
      concurrentSessions: const MetricResultEntity.complete(null),
      prompts: _none,
      decisions: _none,
      finished: _none,
      fatigue: fatigue,
      byAgent: const [],
    );

/// Never touches the real data folder.
class _Fatigue implements FatigueRepository {
  final List<FatigueEntryEntity> entries = [];

  @override
  Future<void> append(FatigueEntryEntity entry) async => entries.add(entry);

  @override
  Future<List<FatigueEntryEntity>> readAll() async => entries;
}

/// Settings already read, without touching the real data folder.
class _Settings extends SettingsNotifier {
  @override
  SettingsState build() =>
      const SettingsState(load: LoadSettingsEntity.studyDefaults);
}

class _Today extends TodayNotifier {
  final _Fatigue fatigue;
  _Today(this.fatigue);

  @override
  DailyReportEntity? build() => report();

  @override
  Future<void> refresh() async =>
      state = report(fatigue: fatigue.entries.lastOrNull?.score);
}

void main() {
  final evening = DateTime(2026, 11, 2, 18);

  test('offered once a day, at its end, while active and unanswered', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final checkIn = container.read(checkInNotifierProvider.notifier);

    expect(checkIn.isOffered(report(), evening, enabled: true), isTrue);
    expect(
      checkIn.isOffered(report(), DateTime(2026, 11, 2, 16, 59), enabled: true),
      isFalse,
    );
    expect(
      checkIn.isOffered(report(fatigue: 3), evening, enabled: true),
      isFalse,
    );
    expect(
      checkIn.isOffered(report(agents: const []), evening, enabled: true),
      isFalse,
    );
    expect(checkIn.isOffered(null, evening, enabled: true), isFalse);

    checkIn.notNow(evening);
    expect(checkIn.isOffered(report(), evening, enabled: true), isFalse);
    // The next day, it is offered again.
    expect(
      checkIn.isOffered(report(), DateTime(2026, 11, 3, 18), enabled: true),
      isTrue,
    );
  });

  test('never offered once the person turned it off', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final checkIn = container.read(checkInNotifierProvider.notifier);

    expect(checkIn.isOffered(report(), evening, enabled: false), isFalse);
  });

  testWidgets('one click records the score, then the card goes', (
    tester,
  ) async {
    final fatigue = _Fatigue();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayNotifierProvider.overrideWith(() => _Today(fatigue)),
          settingsNotifierProvider.overrideWith(_Settings.new),
          recordFatigueUseCaseProvider.overrideWithValue(
            RecordFatigueUseCase(SilentLogger(), fatigue, FixedTestClock()),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(body: CheckInCard(now: () => evening)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('How tired do you feel right now?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('check-in-3')));
    await tester.pumpAndSettle();
    expect(fatigue.entries.single.score, 3);
    expect(find.byKey(const ValueKey('check-in')), findsNothing);
  });

  testWidgets('a forgotten day can be recorded, and corrected', (tester) async {
    final fatigue = _Fatigue();
    final clock = FixedTestClock();
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayNotifierProvider.overrideWith(() => _Today(fatigue)),
          recordFatigueUseCaseProvider.overrideWithValue(
            RecordFatigueUseCase(SilentLogger(), fatigue, clock),
          ),
          getDailyFatigueUseCaseProvider.overrideWithValue(
            GetDailyFatigueUseCase(SilentLogger(), fatigue, clock),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: FatigueDialog())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);

    // Yesterday: 2, then corrected to 4.
    await tester.tap(find.byKey(const ValueKey('fatigue-1-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('fatigue-1-4')));
    await tester.pumpAndSettle();

    final today = DailyReportBuilder.dayOf(clock.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    expect(
      fatigue.entries.map(
        (e) => (DailyReportBuilder.dayOf(e.timestamp), e.score),
      ),
      [(yesterday, 2), (yesterday, 4)],
    );
    expect(
      await GetDailyFatigueUseCase(
        SilentLogger(),
        fatigue,
        clock,
      ).call(param: 2),
      [(today, null), (yesterday, 4)],
    );
  });
}
