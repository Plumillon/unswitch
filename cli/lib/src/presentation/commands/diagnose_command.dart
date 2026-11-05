import 'dart:io';

import '../../di/injector.dart';

/// `unswitch diagnose start|report|stop`: for testers of an agent whose
/// prompts are not yet counted from its transcript. No message text.
class DiagnoseCommand {
  static const String _usage =
      'Usage: unswitch diagnose start|status|report|stop\n'
      '  start   note how your agents report prompts (no message text)\n'
      '  status  on or off\n'
      '  report  print what was noted, to send to the developer\n'
      '  stop    turn it off and delete what was noted\n';

  Future<int> run(List<String> arguments) async {
    final diagnostics = Injector().diagnostics;
    switch (arguments.firstOrNull) {
      case 'start':
        diagnostics.start();
        stdout.writeln(
          'Diagnosis on. In your agent, send: a prompt, a prompt while it is '
          'working, and let it run something in the background. Then run: '
          'unswitch diagnose report',
        );
        return 0;
      case 'status':
        stdout.writeln(diagnostics.isOn ? 'on' : 'off');
        return 0;
      case 'report':
        stdout.write(diagnostics.report());
        return 0;
      case 'stop':
        diagnostics.stop();
        stdout.writeln('Diagnosis off; what it noted is deleted.');
        return 0;
      default:
        stderr.write(_usage);
        return 64;
    }
  }
}
