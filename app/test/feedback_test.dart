import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unswitch_app/core/di/use_case_providers.dart';
import 'package:unswitch_app/data/data_sources/system_data_source.dart';
import 'package:unswitch_app/data/repositories/feedback_repository_impl.dart';
import 'package:unswitch_app/presentation/ui/feedback_view.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'support/fakes.dart';

/// Never runs a command or writes a real file.
class _System implements SystemDataSource {
  bool noting = false;
  final Map<String, String> written = {};
  final List<String> revealed = [];

  @override
  String? get unswitch => '/x/unswitch';

  @override
  Future<String> runUnswitch(List<String> arguments) async =>
      switch (arguments) {
        ['diagnose', 'status'] => noting ? 'on' : 'off',
        ['diagnose', 'start'] => '${noting = true}',
        ['diagnose', 'stop'] => '${noting = false}',
        ['diagnose', 'report'] => 'unswitch diagnose report (no message text)',
        ['status'] => 'claude-code  connected  ~/.claude/settings.json',
        _ => 'Day  Active  Prompts',
      };

  @override
  Future<String> macOSVersion() async => '26.6.2';

  @override
  Future<String> machine() async => 'arm64';

  @override
  Future<String> appVersion() async => '0.1.2';

  @override
  String get desktop => '/Users/me/Desktop';

  @override
  Future<void> reveal(String path) async => revealed.add(path);

  @override
  void write(String path, String text) => written[path] = text;
}

void main() {
  late _System system;
  late FeedbackRepositoryImpl repository;
  setUp(() {
    system = _System();
    repository = FeedbackRepositoryImpl(system, FixedTestClock());
  });

  test(
    'the report: words, versions, agents, figures; prompts if noted',
    () async {
      final path = await repository.createReport('The glyph vanished');
      final text = system.written[path]!;
      expect(path, startsWith('/Users/me/Desktop/Unswitch report '));
      for (final part in [
        'never a prompt or a message',
        'App 0.1.2, macOS 26.6.2, arm64',
        'The glyph vanished',
        'claude-code  connected',
        'Day  Active  Prompts',
        'Not noted',
      ]) {
        expect(text, contains(part));
      }

      await repository.setNotingPrompts(true);
      final noted = system.written[await repository.createReport('')]!;
      expect(noted, contains('unswitch diagnose report (no message text)'));
      expect(noted, contains('(none written)'));
    },
  );

  testWidgets('one click makes the file and shows where it is', (tester) async {
    tester.view.physicalSize = const Size(560, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final logger = SilentLogger();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          getPromptNotingUseCaseProvider.overrideWithValue(
            GetPromptNotingUseCase(logger, repository),
          ),
          setPromptNotingUseCaseProvider.overrideWithValue(
            SetPromptNotingUseCase(logger, repository),
          ),
          createFeedbackReportUseCaseProvider.overrideWithValue(
            CreateFeedbackReportUseCase(logger, repository),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: FeedbackView())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('feedback-noting')));
    await tester.pumpAndSettle();
    expect(system.noting, isTrue);

    await tester.enterText(find.byKey(const ValueKey('feedback-text')), 'Hi');
    await tester.tap(find.byKey(const ValueKey('feedback-create')));
    await tester.pumpAndSettle();
    expect(system.written.values.single, contains('Hi'));
    expect(system.revealed, hasLength(1));
    expect(find.textContaining('Saved on your Desktop'), findsOneWidget);
  });
}
