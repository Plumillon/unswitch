import 'dart:async';

import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/load_entity.dart';
import '../entities/load_settings_entity.dart';
import '../metrics/load_assessor.dart';
import '../metrics/session_tracker.dart';
import '../repositories/agent_capabilities_repository.dart';
import '../repositories/agent_reply_repository.dart';
import '../repositories/event_repository.dart';
import '../repositories/load_settings_repository.dart';
import '../repositories/warning_repository.dart';
import 'use_case.dart';

class GetLoadSettingsUseCase extends FutureUseCase<void, LoadSettingsEntity> {
  final LoadSettingsRepository _loadSettingsRepository;

  GetLoadSettingsUseCase(super._logger, this._loadSettingsRepository);

  @override
  Future<LoadSettingsEntity> call({required void param}) =>
      _loadSettingsRepository.read();
}

/// Saves valid settings; returns false and saves nothing otherwise.
class SaveLoadSettingsUseCase extends FutureUseCase<LoadSettingsEntity, bool> {
  final LoadSettingsRepository _loadSettingsRepository;

  SaveLoadSettingsUseCase(super._logger, this._loadSettingsRepository);

  @override
  Future<bool> call({required LoadSettingsEntity param}) async {
    if (!param.isValid) return false;
    await _loadSettingsRepository.save(param);
    return true;
  }
}

Set<String> _switchingAgents(AgentCapabilitiesRepository capabilities) => {
  for (final c in capabilities.readAll())
    if (c.emits.contains(EventType.humanInput)) c.agent,
};

/// The live load, emitted on every new event, every settings change and every
/// [tick].
class WatchLoadUseCase extends StreamUseCase<void, LoadEntity> {
  final EventRepository _eventRepository;
  final LoadSettingsRepository _loadSettingsRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final Duration tick;
  final LoadAssessor _assessor = const LoadAssessor();

  WatchLoadUseCase(
    super._logger,
    this._eventRepository,
    this._loadSettingsRepository,
    this._agentCapabilitiesRepository,
    this._clock, {
    this.tick = const Duration(minutes: 1),
  });

  @override
  Stream<LoadEntity> call({required void param}) {
    final switchingAgents = _switchingAgents(_agentCapabilitiesRepository);
    final recent = <AgentEventEntity>[];
    var settings = LoadSettingsEntity.studyDefaults;

    LoadEntity snapshot() {
      final now = _clock.now().toUtc();
      final keepFrom = now.subtract(SessionTracker.defaultStaleAfter);
      recent.removeWhere((e) => e.timestamp.isBefore(keepFrom));
      return _assessor.assess(
        recent,
        now: now,
        settings: settings,
        switchingAgents: switchingAgents,
      );
    }

    late final StreamController<LoadEntity> controller;
    final subscriptions = <StreamSubscription<Object>>[];
    Timer? timer;
    controller = StreamController<LoadEntity>(
      onListen: () {
        subscriptions
          ..add(
            _loadSettingsRepository.watch().listen((value) {
              settings = value;
              controller.add(snapshot());
            }, onError: controller.addError),
          )
          ..add(
            _eventRepository.watch().listen((event) {
              recent.add(event);
              controller.add(snapshot());
            }, onError: controller.addError),
          );
        timer = Timer.periodic(tick, (_) => controller.add(snapshot()));
      },
      onCancel: () async {
        timer?.cancel();
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      },
    );
    return controller.stream;
  }
}

/// The load right now, from the end of the history.
class GetCurrentLoadUseCase extends FutureUseCase<void, LoadEntity> {
  final EventRepository _eventRepository;
  final LoadSettingsRepository _loadSettingsRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final Clock _clock;
  final LoadAssessor _assessor = const LoadAssessor();

  GetCurrentLoadUseCase(
    super._logger,
    this._eventRepository,
    this._loadSettingsRepository,
    this._agentCapabilitiesRepository,
    this._clock,
  );

  @override
  Future<LoadEntity> call({required void param}) async {
    final now = _clock.now().toUtc();
    return _assessor.assess(
      await _eventRepository.readSince(
        now.subtract(SessionTracker.defaultStaleAfter),
      ),
      now: now,
      settings: await _loadSettingsRepository.read(),
      switchingAgents: _switchingAgents(_agentCapabilitiesRepository),
    );
  }
}

/// Decides, as the person submits a prompt in [param] (an agent), whether to
/// warn them now: only when overloaded, when warnings are on for that agent,
/// when it can show a message directly, and once per cooldown. Returns the
/// load to warn about, or null.
class CheckOverloadUseCase extends FutureUseCase<String, LoadEntity?> {
  final EventRepository _eventRepository;
  final LoadSettingsRepository _loadSettingsRepository;
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final AgentReplyRepository _agentReplyRepository;
  final WarningRepository _warningRepository;
  final Clock _clock;
  final LoadAssessor _assessor = const LoadAssessor();

  CheckOverloadUseCase(
    super._logger,
    this._eventRepository,
    this._loadSettingsRepository,
    this._agentCapabilitiesRepository,
    this._agentReplyRepository,
    this._warningRepository,
    this._clock,
  );

  @override
  Future<LoadEntity?> call({required String param}) async {
    final settings = await _loadSettingsRepository.read();
    if (!settings.warningsEnabled ||
        settings.warningsDisabledFor.contains(param) ||
        !_agentReplyRepository.canWarn(param)) {
      return null;
    }

    final now = _clock.now().toUtc();
    final last = await _warningRepository.lastWarnedAt();
    if (last != null &&
        now.difference(last) <
            Duration(minutes: settings.warningCooldownMinutes)) {
      return null;
    }

    final load = _assessor.assess(
      await _eventRepository.readSince(
        now.subtract(SessionTracker.defaultStaleAfter),
      ),
      now: now,
      settings: settings,
      switchingAgents: _switchingAgents(_agentCapabilitiesRepository),
    );
    if (load.level != LoadLevel.overloaded) return null;

    await _warningRepository.markWarned(now);
    return load;
  }
}

class WarnInChatInput {
  final String agent;
  final String message;

  const WarnInChatInput({required this.agent, required this.message});
}

/// Shows an already worded warning to the person in an agent's chat.
class WarnInChatUseCase extends FutureUseCase<WarnInChatInput, void> {
  final AgentReplyRepository _agentReplyRepository;

  WarnInChatUseCase(super._logger, this._agentReplyRepository);

  @override
  Future<void> call({required WarnInChatInput param}) =>
      _agentReplyRepository.warn(param.agent, param.message);
}

/// Agents Unswitch knows, and whether each can show a chat warning directly.
class GetWarningAgentsUseCase extends FutureUseCase<void, Map<String, bool>> {
  final AgentCapabilitiesRepository _agentCapabilitiesRepository;
  final AgentReplyRepository _agentReplyRepository;

  GetWarningAgentsUseCase(
    super._logger,
    this._agentCapabilitiesRepository,
    this._agentReplyRepository,
  );

  @override
  Future<Map<String, bool>> call({required void param}) async => {
    for (final c in _agentCapabilitiesRepository.readAll())
      c.agent: _agentReplyRepository.canWarn(c.agent),
  };
}

/// Asks for a one-time test warning on the person's next prompt, in any
/// connected agent that can show one: proof that warnings reach the chat.
class ArmTestWarningUseCase extends FutureUseCase<void, void> {
  final WarningRepository _warningRepository;

  ArmTestWarningUseCase(super._logger, this._warningRepository);

  @override
  Future<void> call({required void param}) => _warningRepository.armTest();
}

/// As the person submits a prompt in [param] (an agent): true when a test
/// warning was asked for and this agent can show it. An agent that cannot
/// leaves the request for the next one that can.
class TakeTestWarningUseCase extends FutureUseCase<String, bool> {
  final WarningRepository _warningRepository;
  final AgentReplyRepository _agentReplyRepository;

  TakeTestWarningUseCase(
    super._logger,
    this._warningRepository,
    this._agentReplyRepository,
  );

  @override
  Future<bool> call({required String param}) async =>
      _agentReplyRepository.canWarn(param) &&
      await _warningRepository.takeTest();
}
