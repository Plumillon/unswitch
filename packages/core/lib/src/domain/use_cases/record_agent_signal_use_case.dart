import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../repositories/agent_signal_repository.dart';
import '../repositories/event_repository.dart';
import 'use_case.dart';

class RecordAgentSignalInput {
  final String agent;
  final String nativeEvent;

  const RecordAgentSignalInput({
    required this.agent,
    required this.nativeEvent,
  });
}

/// Translates what an agent just reported and appends it as one canonical
/// event. Returns null when the native event has no canonical meaning.
class RecordAgentSignalUseCase
    extends FutureUseCase<RecordAgentSignalInput, AgentEventEntity?> {
  final AgentSignalRepository _agentSignalRepository;
  final EventRepository _eventRepository;
  final Clock _clock;

  RecordAgentSignalUseCase(
    super._logger,
    this._agentSignalRepository,
    this._eventRepository,
    this._clock,
  );

  @override
  Future<AgentEventEntity?> call({
    required RecordAgentSignalInput param,
  }) async {
    final signal = await _agentSignalRepository.readSignal(
      agent: param.agent,
      nativeEvent: param.nativeEvent,
    );
    if (signal == null) return null;

    final event = AgentEventEntity(
      timestamp: _clock.now().toUtc(),
      type: signal.type,
      agent: signal.agent,
      sessionKey: AgentEventEntity.sessionKeyOf(
        agent: signal.agent,
        nativeSessionId: signal.nativeSessionId,
      ),
      project: signal.project,
      adapterVersion: signal.adapterVersion,
    );
    await _eventRepository.append(event);
    return event;
  }
}
