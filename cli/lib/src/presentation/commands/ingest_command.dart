import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';
import '../loggers.dart';

/// `unswitch ingest <agent> <native-event>`, called by agent hooks.
///
/// Never fails: every error is swallowed and the process exits 0, so a
/// missing or unwritable data folder can never break an agent session.
class IngestCommand {
  Future<void> run(List<String> arguments) async {
    if (arguments.length < 2) return;
    try {
      await Injector(logger: SilentLogger()).recordAgentSignalUseCase().execute(
        param: RecordAgentSignalInput(
          agent: arguments[0],
          nativeEvent: arguments[1],
        ),
      );
    } catch (_) {
      // Recording is best effort; the agent must never notice.
    }
  }
}
