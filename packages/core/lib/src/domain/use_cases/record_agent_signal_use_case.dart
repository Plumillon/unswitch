import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../entities/agent_signal_entity.dart';
import '../entities/event_type.dart';
import '../repositories/agent_signal_repository.dart';
import '../repositories/event_repository.dart';
import '../repositories/pending_decision_repository.dart';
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
/// event, after the prompts its transcript shows since the last read (each at
/// its own time). Returns the hook's event: null when it has no canonical
/// meaning, or for `agent.working` when no decision was pending (an agent
/// works constantly, only the first work after a decision says something).
/// A prompt submission whose sender is not known yet is returned but not
/// stored: it is only the moment a warning may be shown.
class RecordAgentSignalUseCase
    extends FutureUseCase<RecordAgentSignalInput, AgentEventEntity?> {
  final AgentSignalRepository _agentSignalRepository;
  final EventRepository _eventRepository;
  final PendingDecisionRepository _pendingDecisionRepository;
  final Clock _clock;

  RecordAgentSignalUseCase(
    super._logger,
    this._agentSignalRepository,
    this._eventRepository,
    this._pendingDecisionRepository,
    this._clock,
  );

  @override
  Future<AgentEventEntity?> call({
    required RecordAgentSignalInput param,
  }) async {
    final signals = await _agentSignalRepository.readSignals(
      agent: param.agent,
      nativeEvent: param.nativeEvent,
    );
    try {
      for (final prompt in signals.fromTranscript) {
        await _record(prompt);
      }
      await _agentSignalRepository.commitTranscript();
    } catch (_) {
      await _agentSignalRepository.releaseTranscript();
      rethrow;
    }
    final signal = signals.hook;
    if (signal == null) return null;
    return _record(signal);
  }

  Future<AgentEventEntity?> _record(AgentSignalEntity signal) async {
    final sessionKey = AgentEventEntity.sessionKeyOf(
      agent: signal.agent,
      nativeSessionId: signal.nativeSessionId,
    );

    if (!signal.recorded) {
      return AgentEventEntity(
        timestamp: _clock.now().toUtc(),
        type: signal.type,
        agent: signal.agent,
        sessionKey: sessionKey,
        project: signal.project,
        adapterVersion: signal.adapterVersion,
      );
    }

    switch (signal.type) {
      case EventType.agentNeedsInput:
        await _pendingDecisionRepository.markPending(sessionKey);
      case EventType.agentWorking:
        if (!await _pendingDecisionRepository.clear(sessionKey)) return null;
      case EventType.humanInput ||
          EventType.agentDone ||
          EventType.sessionStart ||
          EventType.sessionEnd:
        await _pendingDecisionRepository.clear(sessionKey);
    }

    final event = AgentEventEntity(
      timestamp: (signal.timestamp ?? _clock.now()).toUtc(),
      type: signal.type,
      agent: signal.agent,
      sessionKey: sessionKey,
      project: signal.project,
      adapterVersion: signal.adapterVersion,
    );
    await _eventRepository.append(event);
    return event;
  }
}
