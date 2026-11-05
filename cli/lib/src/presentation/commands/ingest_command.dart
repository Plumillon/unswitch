import 'package:unswitch_core/unswitch_core.dart';

import '../../di/injector.dart';
import '../formatters/load_formatter.dart';
import '../loggers.dart';

/// `unswitch ingest <agent> <native-event>`, called by agent hooks.
///
/// Never fails: every error is swallowed and the process exits 0, so a
/// missing or unwritable data folder can never break an agent session.
/// Prints nothing, except a warning in the agent's own format when the
/// person is overloaded as they submit a prompt.
class IngestCommand {
  /// For the app's system notification: when, which kind, which session.
  Future<void> _record(
    Injector injector,
    AgentEventEntity event,
    WarningKind kind,
  ) => injector.recordShownWarningUseCase().execute(
    param: ShownWarningEntity(
      at: event.timestamp,
      kind: kind,
      sessionKey: event.sessionKey,
    ),
  );

  Future<void> run(List<String> arguments) async {
    if (arguments.length < 2) return;
    try {
      final injector = Injector(logger: SilentLogger());
      final event = await injector
          .recordAgentSignalUseCase(arguments[0], arguments[1])
          .execute(
            param: RecordAgentSignalInput(
              agent: arguments[0],
              nativeEvent: arguments[1],
            ),
          );
      // A prompt is a breakpoint: the only moment a warning may be shown.
      if (event?.type != EventType.humanInput) return;
      if (await injector.takeTestWarningUseCase().execute(
        param: TakeTestWarningInput(
          agent: event!.agent,
          sessionKey: event.sessionKey,
        ),
      )) {
        await injector.warnInChatUseCase().execute(
          param: WarnInChatInput(
            agent: event.agent,
            message: const LoadFormatter().testWarning(),
          ),
        );
        await _record(injector, event, WarningKind.test);
        return;
      }
      final load = await injector.checkOverloadUseCase().execute(
        param: event.agent,
      );
      if (load == null) return;
      await injector.warnInChatUseCase().execute(
        param: WarnInChatInput(
          agent: event.agent,
          message: const LoadFormatter().warning(load),
        ),
      );
      await _record(injector, event, WarningKind.overload);
    } catch (_) {
      // Recording is best effort; the agent must never notice.
    }
  }
}
