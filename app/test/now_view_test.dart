import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/presentation/notifiers/attention_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/states/attention_state.dart';
import 'package:unswitch_app/presentation/notifiers/today_notifier.dart';
import 'package:flutter/services.dart';
import 'package:unswitch_app/presentation/notifiers/app_tab_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/window_mode_notifier.dart';
import 'package:unswitch_app/presentation/ui/glance_view.dart';
import 'package:unswitch_app/presentation/ui/now_view.dart';
import 'package:unswitch_core/unswitch_core.dart';

class _Attention extends AttentionNotifier {
  @override
  AttentionState build() => AttentionState(
    queue: WaitingQueueEntity(
      sessions: [
        WaitingSessionEntity(
          sessionKey: 'claude-code:a',
          agent: 'claude-code',
          project: '3f9a12ffff',
          reason: WaitReason.done,
          since: DateTime(2026, 10, 27, 14, 32).toUtc(),
        ),
      ],
      quality: DataQuality.complete,
      excludedAgents: const [],
      asOf: DateTime.utc(2026),
    ),
    load: const LoadEntity(
      settings: LoadSettingsEntity.studyDefaults,
      level: LoadLevel.overloaded,
      signals: {LoadSignal.fastSwitching, LoadSignal.veryFastSwitching},
      isMeaningful: true,
      observed: Duration(minutes: 40),
      switches: 24,
      switchesPerHour: 36,
      openSessions: 3,
      longestGap: Duration(minutes: 2),
    ),
  );
}

class _Today extends TodayNotifier {
  @override
  DailyReportEntity? build() => DailyReportEntity(
    day: DateTime(2026, 10, 27),
    activeAgents: const ['claude-code'],
    activeTime: const Duration(hours: 1),
    switchesPerHour: const MetricResultEntity.complete(36),
    responseLatency: const MetricResultEntity(
      value: null,
      quality: DataQuality.complete,
    ),
    concurrentSessions: const MetricResultEntity.complete(
      ConcurrencyEntity(max: 3, average: 2),
    ),
    prompts: const MetricResultEntity.complete(12),
    decisions: const MetricResultEntity.complete(2),
    finished: const MetricResultEntity.complete(7),
    fatigue: 3,
    byAgent: const [],
  );
}

void main() {
  testWidgets('the menu\'s figures, with thresholds and today\'s report', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          attentionNotifierProvider.overrideWith(_Attention.new),
          todayNotifierProvider.overrideWith(_Today.new),
        ],
        child: const MaterialApp(home: Scaffold(body: NowView())),
      ),
    );
    await tester.pumpAndSettle();

    // The headline and the legend.
    expect(find.text('Overloaded'), findsNWidgets(2));
    expect(find.text('36.0 an hour'), findsOneWidget);
    // Prompts per hour: a plain figure, no scale.
    expect(find.byKey(const ValueKey('load-prompts')), findsOneWidget);
    expect(find.text('Prompts'), findsOneWidget);
    expect(
      find.text('Pick one session. The others can wait 10 minutes.'),
      findsOneWidget,
    );
    // At a glance: a scale with a dot per signal, explained only on click.
    expect(find.byKey(const ValueKey('scale-dot')), findsWidgets);
    expect(find.textContaining('Parnin and Rugaber'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('why-fastSwitching')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Parnin and Rugaber'), findsOneWidget);
    expect(find.text('Switches between sessions'), findsOneWidget);
    // No list of waiting sessions: it would invite switching.
    expect(find.text('Ready when you are'), findsNothing);
    expect(find.textContaining('3f9a12'), findsNothing);
    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('Decisions asked'), findsOneWidget);
  });

  testWidgets('the glance: the level card, and links to the full window', (
    tester,
  ) async {
    final calls = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('unswitch/window'), (
          call,
        ) async {
          if (call.method != 'fitGlance') calls.add(call.method);
          return null;
        });
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [attentionNotifierProvider.overrideWith(_Attention.new)],
    );
    addTearDown(container.dispose);
    container.read(windowModeNotifierProvider.notifier).show(WindowMode.glance);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: GlanceView())),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Pick one session. The others can wait 10 minutes.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('glance-history')));
    await tester.pumpAndSettle();
    expect(container.read(windowModeNotifierProvider), WindowMode.full);
    expect(container.read(appTabNotifierProvider), AppTab.history);
    expect(calls, ['show']);
  });
}
