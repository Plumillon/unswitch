import 'dart:async';

import '../clock.dart';
import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';
import '../entities/load_entity.dart';
import '../entities/load_settings_entity.dart';
import '../entities/shown_warning_entity.dart';
import '../entities/test_warning_entity.dart';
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

/// Asks for a test of the chat warning: for [TestWarningEntity.lifetime],
/// every session that sends a prompt shows one test line, once.
class ArmTestWarningUseCase extends FutureUseCase<void, TestWarningEntity> {
  final WarningRepository _warningRepository;
  final Clock _clock;

  ArmTestWarningUseCase(super._logger, this._warningRepository, this._clock);

  @override
  Future<TestWarningEntity> call({required void param}) async {
    final test = TestWarningEntity(requestedAt: _clock.now().toUtc());
    await _warningRepository.saveTest(test);
    return test;
  }
}

class TakeTestWarningInput {
  final String agent;
  final String sessionKey;

  const TakeTestWarningInput({required this.agent, required this.sessionKey});
}

/// As the person submits a prompt: true when a test is active, this session
/// has not shown it yet, and its agent can show it. Records the session.
class TakeTestWarningUseCase extends FutureUseCase<TakeTestWarningInput, bool> {
  final WarningRepository _warningRepository;
  final AgentReplyRepository _agentReplyRepository;
  final Clock _clock;

  TakeTestWarningUseCase(
    super._logger,
    this._warningRepository,
    this._agentReplyRepository,
    this._clock,
  );

  @override
  Future<bool> call({required TakeTestWarningInput param}) async {
    if (!_agentReplyRepository.canWarn(param.agent)) return false;
    final test = await _warningRepository.readTest();
    if (test == null ||
        !test.isActiveAt(_clock.now().toUtc()) ||
        test.shownIn.contains(param.sessionKey)) {
      return false;
    }
    await _warningRepository.saveTest(
      TestWarningEntity(
        requestedAt: test.requestedAt,
        shownIn: [...test.shownIn, param.sessionKey],
      ),
    );
    return true;
  }
}

/// The test last asked for, to say where it was shown.
class GetTestWarningUseCase extends FutureUseCase<void, TestWarningEntity?> {
  final WarningRepository _warningRepository;

  GetTestWarningUseCase(super._logger, this._warningRepository);

  @override
  Future<TestWarningEntity?> call({required void param}) =>
      _warningRepository.readTest();
}

/// Records a warning that reached a chat, for the system notification.
class RecordShownWarningUseCase
    extends FutureUseCase<ShownWarningEntity, void> {
  final WarningRepository _warningRepository;

  RecordShownWarningUseCase(super._logger, this._warningRepository);

  @override
  Future<void> call({required ShownWarningEntity param}) =>
      _warningRepository.recordShown(param);
}

/// Each warning that reaches a chat from now on.
class WatchShownWarningsUseCase
    extends StreamUseCase<void, ShownWarningEntity> {
  final WarningRepository _warningRepository;

  WatchShownWarningsUseCase(super._logger, this._warningRepository);

  @override
  Stream<ShownWarningEntity> call({required void param}) =>
      _warningRepository.watchShown();
}
