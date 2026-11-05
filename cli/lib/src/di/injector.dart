import 'dart:io';

import 'package:unswitch_adapters/unswitch_adapters.dart';
import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';

import '../presentation/loggers.dart';
import '../presentation/system_clock.dart';
import '../data/diagnostics_data_source.dart';

/// Composition root: the only place that knows every layer.
class Injector {
  static const List<AgentAdapter> adapters = registeredAdapters;

  final Logger _logger;
  final Clock _clock = SystemClock();
  late final FileDataSource _fileDataSource = FileDataSource(
    FileDataSource.defaultFolder(Platform.environment),
  );

  Injector({Logger? logger}) : _logger = logger ?? StderrLogger();

  EventRepository _eventRepository() =>
      EventRepositoryImpl(_fileDataSource, const AgentEventMapper());

  FatigueRepository _fatigueRepository() =>
      FatigueRepositoryImpl(_fileDataSource, const FatigueEntryMapper());

  late final DiagnosticsDataSource diagnostics = DiagnosticsDataSource(
    FileDataSource.defaultFolder(Platform.environment),
  );

  /// [agent] and [nativeEvent]: noted while `unswitch diagnose` is on.
  RecordAgentSignalUseCase recordAgentSignalUseCase([
    String agent = '',
    String nativeEvent = '',
  ]) => RecordAgentSignalUseCase(
    _logger,
    AgentSignalRepositoryImpl(
      diagnostics.isOn
          ? DiagnosingStdinDataSource(diagnostics, agent, nativeEvent)
          : StdinDataSource(),
      TranscriptDataSource(FileDataSource.defaultFolder(Platform.environment)),
      adapters,
      const AgentSignalMapper(),
      Platform.environment,
    ),
    _eventRepository(),
    PendingDecisionRepositoryImpl(
      _fileDataSource,
      const PendingDecisionMapper(),
    ),
    _clock,
  );

  RecordFatigueUseCase recordFatigueUseCase() =>
      RecordFatigueUseCase(_logger, _fatigueRepository(), _clock);

  AgentConnectionRepository _agentConnectionRepository() =>
      AgentConnectionRepositoryImpl(
        ConfigFileDataSource(),
        registeredConnectors,
        Platform.environment,
        _fileDataSource,
      );

  ConnectAgentsUseCase connectAgentsUseCase() =>
      ConnectAgentsUseCase(_logger, _agentConnectionRepository());

  DisconnectAgentsUseCase disconnectAgentsUseCase() =>
      DisconnectAgentsUseCase(_logger, _agentConnectionRepository());

  GetAgentConnectionsUseCase getAgentConnectionsUseCase() =>
      GetAgentConnectionsUseCase(_logger, _agentConnectionRepository());

  LoadSettingsRepository _loadSettingsRepository() =>
      LoadSettingsRepositoryImpl(_fileDataSource, const LoadSettingsMapper());

  CheckOverloadUseCase checkOverloadUseCase() => CheckOverloadUseCase(
    _logger,
    _eventRepository(),
    _loadSettingsRepository(),
    AgentCapabilitiesRepositoryImpl(adapters),
    WarningRepositoryImpl(_fileDataSource, const WarningTimeMapper()),
    _clock,
  );

  WarnInChatUseCase warnInChatUseCase() => WarnInChatUseCase(
    _logger,
    AgentReplyRepositoryImpl(StdoutDataSource(), adapters),
  );

  WarningRepository _warningRepository() =>
      WarningRepositoryImpl(_fileDataSource, const WarningTimeMapper());

  ArmTestWarningUseCase armTestWarningUseCase() =>
      ArmTestWarningUseCase(_logger, _warningRepository(), _clock);

  RecordShownWarningUseCase recordShownWarningUseCase() =>
      RecordShownWarningUseCase(_logger, _warningRepository());

  GetTestWarningUseCase getTestWarningUseCase() =>
      GetTestWarningUseCase(_logger, _warningRepository());

  TakeTestWarningUseCase takeTestWarningUseCase() =>
      TakeTestWarningUseCase(_logger, _warningRepository(), _clock);

  GetCurrentLoadUseCase getCurrentLoadUseCase() => GetCurrentLoadUseCase(
    _logger,
    _eventRepository(),
    _loadSettingsRepository(),
    AgentCapabilitiesRepositoryImpl(adapters),
    _clock,
  );

  BuildDailyReportsUseCase buildDailyReportsUseCase() =>
      BuildDailyReportsUseCase(
        _logger,
        _eventRepository(),
        _fatigueRepository(),
        AgentCapabilitiesRepositoryImpl(adapters),
        _clock,
      );
}
