import 'dart:io';

import 'src/presentation/commands/fatigue_command.dart';
import 'src/presentation/commands/ingest_command.dart';
import 'src/presentation/commands/report_command.dart';

const String usage = '''
Usage: unswitch <command>

  ingest <agent> <native-event>   Record one agent event (payload on stdin). Used by hooks.
  fatigue <1-5>                   Record today's end-of-day fatigue.
  report [--days N] [--by-agent]  Daily metrics.
''';

Future<int> runCli(List<String> arguments) async {
  if (arguments.isEmpty) {
    stderr.write(usage);
    return 64;
  }
  final rest = arguments.sublist(1);
  switch (arguments.first) {
    case 'ingest':
      await IngestCommand().run(rest);
      return 0;
    case 'fatigue':
      return FatigueCommand().run(rest);
    case 'report':
      return ReportCommand().run(rest);
    case '--help' || '-h' || 'help':
      stdout.write(usage);
      return 0;
    default:
      stderr.write(usage);
      return 64;
  }
}
