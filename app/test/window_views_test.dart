import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/core/di/presentation_providers.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/presentation/notifiers/agents_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/attention_notifier.dart';
import 'package:unswitch_app/presentation/notifiers/states/attention_state.dart';
import 'package:unswitch_app/presentation/notifiers/states/agents_state.dart';
import 'package:unswitch_app/presentation/notifications/system_notifications.dart';
import 'package:unswitch_app/presentation/notifiers/welcome_notifier.dart';
import 'package:unswitch_app/presentation/ui/history_view.dart';
import 'package:unswitch_app/presentation/ui/settings_view.dart';
import 'package:unswitch_app/presentation/ui/welcome_view.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

/// Never touches a real configuration: tests must not reach the home folder.
class FakeAgents extends AgentsNotifier {
  int connectAllCalls = 0;
  final List<String> added = [];

  @override
  AgentsState build() => const AgentsState(
    ingestCommand: '/Applications/Unswitch.app/Contents/Helpers/unswitch',
    connections: [
      AgentConnectionEntity(
        agent: 'claude-code',
        location: '/Users/me/.claude/settings.json',
        connected: true,
      ),
      AgentConnectionEntity(
        agent: 'claude-code',
        location: '/Users/me/Library/Application Support/orca/claude-profiles/p1/home/settings.json',
        connected: false,
      ),
    ],
  );

  @override
  Future<void> connectAll() async => connectAllCalls++;

  @override
  Future<void> addFolder(String folder) async => added.add(folder);
}

/// Never reads the real data folder.
class FakeAttention extends AttentionNotifier {
  @override
  AttentionState build() => AttentionState();
}

class FakeNotifications implements SystemNotifications {
  int asked = 0;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }

  @override
  Future<bool> show({required String title, required String body}) async =>
      true;
}

void main() {
  late FakeLoadSettingsRepository settings;
  late FakeAgents agents;
  late FakeWarnings warnings;
  late FakeNotifications notifications;
  setUp(() {
    notifications = FakeNotifications();
    agents = FakeAgents();
    warnings = FakeWarnings();
  });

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
          armTestWarningUseCaseProvider.overrideWithValue(
            ArmTestWarningUseCase(logger, warnings, FixedTestClock()),
          ),
          getWarningAgentsUseCaseProvider.overrideWithValue(
            GetWarningAgentsUseCase(logger, FakeCapabilities(), FakeReplies()),
          ),
          agentsNotifierProvider.overrideWith(() => agents),
          attentionNotifierProvider.overrideWith(FakeAttention.new),
          systemNotificationsProvider.overrideWithValue(notifications),
          getDailyFatigueUseCaseProvider.overrideWithValue(
            GetDailyFatigueUseCase(logger, FakeFatigue(), FixedTestClock()),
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

  testWidgets('history: time overloaded, a bar per day, a table view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(560, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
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
    expect(find.text('overloaded this week'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget); // longest stretch
    expect(find.text('longest overloaded stretch, Mon 26 Oct'), findsOneWidget);
    expect(find.text('no activity'), findsOneWidget); // the 27th
    // The legend names every level.
    for (final level in ['Calm', 'Busy', 'Overloaded']) {
      expect(find.text(level), findsOneWidget);
    }

    await tester.tap(find.text('Show as table'));
    await tester.pumpAndSettle();
    expect(find.text('Longest'), findsOneWidget);
    expect(find.text('Tue 27 Oct'), findsOneWidget);
  });

  testWidgets('settings: an invalid rule is refused, a valid one saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const SettingsView()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-advanced')));
    await tester.pumpAndSettle();

    // Second field: overloaded from (30). Below busy (6) is invalid.
    final overloaded = find.byKey(const ValueKey('rule-1'));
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

    await tester.tap(find.byKey(const ValueKey('back-Settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('settings-agents')));
    await tester.pumpAndSettle();
    // The agents page: Cursor cannot show a chat message, so it is warned by
    // notification.
    expect(
      find.text('No message in its chat: notification only'),
      findsOneWidget,
    );
  });

  testWidgets(
    'agents: what is connected, connect all in one click, add a folder',
    (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(host(const SettingsView()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('settings-agents')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('1 of 2 configurations connected'),
        findsOneWidget,
      );
      expect(find.text('claude-code  ~/.claude/settings.json'), findsOneWidget);

      await tester.tap(find.text('Connect all'));
      expect(agents.connectAllCalls, 1);

      await tester.enterText(
        find.widgetWithText(TextField, '/path/to/configuration/folder'),
        '/Users/me/other-launcher/profile',
      );
      await tester.tap(find.text('Add'));
      expect(agents.added, ['/Users/me/other-launcher/profile']);
    },
  );

  testWidgets('settings: a test warning is one click away', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const SettingsView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('test-warning')));
    await tester.pumpAndSettle();
    expect(warnings.armed, isTrue);
    expect(find.textContaining('Test ready for 10 min'), findsOneWidget);
  });

  testWidgets('welcome: one step at a time, ending on the last choices', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(560, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const WelcomeView()));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WelcomeView)),
    );
    container.read(welcomeNotifierProvider.notifier).start();
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('welcome-connect')));
    await tester.pumpAndSettle();
    expect(agents.connectAllCalls, 1);
    // One row per agent, whatever its number of profiles.
    expect(find.text('Claude Code'), findsOneWidget);
    expect(find.text('Not on this Mac'), findsNWidgets(2)); // Codex, Cursor
    expect(
      find.textContaining('Sessions already open pick this up'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    expect(notifications.asked, 0);
    await tester.tap(find.byKey(const ValueKey('welcome-allow')));
    await tester.pumpAndSettle();
    expect(notifications.asked, 1);
    // Allowed: straight on to how to read it.
    expect(find.text('How to read it'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('welcome-back')));
    await tester.pumpAndSettle();
    // Already allowed: the step only says so, and goes on.
    expect(find.text('Allow notifications'), findsOneWidget);
    expect(find.byKey(const ValueKey('welcome-allow')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pumpAndSettle();
    expect(find.text('You are set'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('welcome-test')));
    await tester.pumpAndSettle();
    expect(await warnings.readTest(), isNotNull);
    expect(find.textContaining('Ready: send a prompt'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('welcome-fatigue')));
    await tester.pumpAndSettle();
    expect(settings.saved.fatigueCheckIn, isFalse);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(container.read(welcomeNotifierProvider).showing, isFalse);
  });

  testWidgets('settings: the daily fatigue question can be turned off', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(const SettingsView()));
    await tester.pumpAndSettle();

    // Saved at once, like every switch on the main page.
    await tester.tap(find.byKey(const ValueKey('fatigue-check-in')));
    await tester.pumpAndSettle();
    expect(settings.saved.fatigueCheckIn, isFalse);
  });
}
