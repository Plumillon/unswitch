import 'dart:io';

import 'src/presentation/commands/connection_commands.dart';
import 'src/presentation/commands/diagnose_command.dart';
import 'src/presentation/commands/fatigue_command.dart';
import 'src/presentation/commands/ingest_command.dart';
import 'src/presentation/commands/load_command.dart';
import 'src/presentation/commands/report_command.dart';
import 'src/presentation/commands/test_warning_command.dart';

const String usage = '''
Usage: unswitch <command>

  connect [--config-dir DIR]...     Make your agents report to Unswitch (open sessions too).
  disconnect [--config-dir DIR]...  Stop it; your own hooks and settings stay.
  status [--config-dir DIR]...      Which agent configurations are connected.
  ingest <agent> <native-event>   Record one agent event (payload on stdin). Used by hooks.
  fatigue <1-5>                   Record today's end-of-day fatigue.
  load                            The live load indicator (steady, stretched, overloaded).
  test-warning                    Show a test warning on your next prompt.
  report [--days N] [--by-agent]  Daily metrics.
  diagnose start|report|stop      For testers: how an agent reports prompts (no text).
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
    case 'connect' || 'disconnect' || 'status':
      return ConnectionCommand(arguments.first).run(rest);
    case 'fatigue':
      return FatigueCommand().run(rest);
    case 'test-warning':
      return TestWarningCommand().run(rest);
    case 'load':
      return LoadCommand().run(rest);
    case 'report':
      return ReportCommand().run(rest);
    case 'diagnose':
      return DiagnoseCommand().run(rest);
    case '--help' || '-h' || 'help':
      stdout.write(usage);
      return 0;
    default:
      stderr.write(usage);
      return 64;
  }
}
