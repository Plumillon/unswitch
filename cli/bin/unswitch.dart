import 'dart:io';

import 'package:unswitch_cli/unswitch_cli.dart';

Future<void> main(List<String> arguments) async {
  int code;
  try {
    code = await runCli(arguments);
  } catch (_) {
    // A hook must never see a failure.
    code = arguments.firstOrNull == 'ingest' ? 0 : 1;
  }
  await Future.wait([stdout.flush(), stderr.flush()]);
  exit(code);
}
