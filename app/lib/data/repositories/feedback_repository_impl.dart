import 'package:unswitch_core/unswitch_core.dart';

import '../data_sources/system_data_source.dart';

class FeedbackRepositoryImpl implements FeedbackRepository {
  final SystemDataSource _systemDataSource;
  final Clock _clock;

  FeedbackRepositoryImpl(this._systemDataSource, this._clock);

  @override
  Future<bool> isNotingPrompts() async =>
      await _systemDataSource.runUnswitch(['diagnose', 'status']) == 'on';

  @override
  Future<void> setNotingPrompts(bool on) =>
      _systemDataSource.runUnswitch(['diagnose', on ? 'start' : 'stop']);

  @override
  Future<String> createReport(String feedback) async {
    final now = _clock.now();
    String two(int n) => '$n'.padLeft(2, '0');
    final stamp =
        '${now.year}-${two(now.month)}-${two(now.day)} '
        '${two(now.hour)}.${two(now.minute)}';
    final noting = await isNotingPrompts();
    final text = [
      'Unswitch report, created $stamp',
      'This file holds figures and settings, never a prompt or a message.',
      '',
      'App ${await _systemDataSource.appVersion()}, '
          'macOS ${await _systemDataSource.macOSVersion()}, '
          '${await _systemDataSource.machine()}',
      '',
      '## Feedback',
      feedback.isEmpty ? '(none written)' : feedback,
      '',
      '## Agents',
      await _systemDataSource.runUnswitch(['status']),
      '',
      '## Last 7 days',
      await _systemDataSource.runUnswitch([
        'report',
        '--days',
        '7',
        '--by-agent',
      ]),
      '',
      '## How the agents report prompts (no message text)',
      noting
          ? await _systemDataSource.runUnswitch(['diagnose', 'report'])
          : 'Not noted. To include it: turn on "Note how my agents report '
                'prompts", use your agents a few minutes, create a new report.',
      '',
    ].join('\n');
    final path = '${_systemDataSource.desktop}/Unswitch report $stamp.txt';
    _systemDataSource.write(path, text);
    return path;
  }

  @override
  Future<void> reveal(String path) => _systemDataSource.reveal(path);
}
