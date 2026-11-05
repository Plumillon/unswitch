import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import 'clock_providers.dart';
import 'logger_providers.dart';
import 'repository_providers.dart';

final watchWaitingQueueUseCaseProvider = Provider<WatchWaitingQueueUseCase>(
  (ref) => WatchWaitingQueueUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final watchTodayPaceUseCaseProvider = Provider<WatchTodayPaceUseCase>(
  (ref) => WatchTodayPaceUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final getLaunchAtLoginUseCaseProvider = Provider<GetLaunchAtLoginUseCase>(
  (ref) => GetLaunchAtLoginUseCase(
    ref.watch(loggerProvider),
    ref.watch(loginItemRepositoryProvider),
  ),
);

final setLaunchAtLoginUseCaseProvider = Provider<SetLaunchAtLoginUseCase>(
  (ref) => SetLaunchAtLoginUseCase(
    ref.watch(loggerProvider),
    ref.watch(loginItemRepositoryProvider),
  ),
);

final watchLoadUseCaseProvider = Provider<WatchLoadUseCase>(
  (ref) => WatchLoadUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(loadSettingsRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final getLoadSettingsUseCaseProvider = Provider<GetLoadSettingsUseCase>(
  (ref) => GetLoadSettingsUseCase(
    ref.watch(loggerProvider),
    ref.watch(loadSettingsRepositoryProvider),
  ),
);

final saveLoadSettingsUseCaseProvider = Provider<SaveLoadSettingsUseCase>(
  (ref) => SaveLoadSettingsUseCase(
    ref.watch(loggerProvider),
    ref.watch(loadSettingsRepositoryProvider),
  ),
);

final getWarningAgentsUseCaseProvider = Provider<GetWarningAgentsUseCase>(
  (ref) => GetWarningAgentsUseCase(
    ref.watch(loggerProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(agentReplyRepositoryProvider),
  ),
);

final buildLoadHistoryUseCaseProvider = Provider<BuildLoadHistoryUseCase>(
  (ref) => BuildLoadHistoryUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(loadSettingsRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final recordFatigueUseCaseProvider = Provider<RecordFatigueUseCase>(
  (ref) => RecordFatigueUseCase(
    ref.watch(loggerProvider),
    ref.watch(fatigueRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final getDailyFatigueUseCaseProvider = Provider<GetDailyFatigueUseCase>(
  (ref) => GetDailyFatigueUseCase(
    ref.watch(loggerProvider),
    ref.watch(fatigueRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final buildDailyReportsUseCaseProvider = Provider<BuildDailyReportsUseCase>(
  (ref) => BuildDailyReportsUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(fatigueRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final connectAgentsUseCaseProvider = Provider<ConnectAgentsUseCase>(
  (ref) => ConnectAgentsUseCase(
    ref.watch(loggerProvider),
    ref.watch(agentConnectionRepositoryProvider),
  ),
);

final disconnectAgentsUseCaseProvider = Provider<DisconnectAgentsUseCase>(
  (ref) => DisconnectAgentsUseCase(
    ref.watch(loggerProvider),
    ref.watch(agentConnectionRepositoryProvider),
  ),
);

final getAgentConnectionsUseCaseProvider = Provider<GetAgentConnectionsUseCase>(
  (ref) => GetAgentConnectionsUseCase(
    ref.watch(loggerProvider),
    ref.watch(agentConnectionRepositoryProvider),
  ),
);

final needsSetupUseCaseProvider = Provider<NeedsSetupUseCase>(
  (ref) => NeedsSetupUseCase(
    ref.watch(loggerProvider),
    ref.watch(agentConnectionRepositoryProvider),
    ref.watch(eventRepositoryProvider),
  ),
);

/// The `unswitch` the agents' hooks call: the copy inside this app bundle
/// (Contents/Helpers), else one installed with `make install`. Null when
/// neither exists, and connecting is then unavailable.
final ingestCommandProvider = Provider<String?>((ref) {
  final contents = File(Platform.resolvedExecutable).parent.parent.path;
  final home = Platform.environment['HOME'];
  for (final candidate in [
    '$contents/Helpers/unswitch',
    if (home != null) '$home/.local/bin/unswitch',
  ]) {
    if (File(candidate).existsSync()) return candidate;
  }
  return null;
});

final forgetConfigurationFolderUseCaseProvider =
    Provider<ForgetConfigurationFolderUseCase>(
      (ref) => ForgetConfigurationFolderUseCase(
        ref.watch(loggerProvider),
        ref.watch(agentConnectionRepositoryProvider),
      ),
    );

/// Whether this copy may keep connections current by itself: only an
/// installed app. A build run from its build folder (development) inherits
/// the developer's shell, real profiles included, so it never writes on its
/// own; "Connect all" still works.
final autoConnectAllowedProvider = Provider<bool>(
  (ref) => !Platform.resolvedExecutable.contains('/Build/Products/'),
);

final armTestWarningUseCaseProvider = Provider<ArmTestWarningUseCase>(
  (ref) => ArmTestWarningUseCase(
    ref.watch(loggerProvider),
    ref.watch(warningRepositoryProvider),
    ref.watch(clockProvider),
  ),
);

final watchShownWarningsUseCaseProvider = Provider<WatchShownWarningsUseCase>(
  (ref) => WatchShownWarningsUseCase(
    ref.watch(loggerProvider),
    ref.watch(warningRepositoryProvider),
  ),
);

final getPromptNotingUseCaseProvider = Provider<GetPromptNotingUseCase>(
  (ref) => GetPromptNotingUseCase(
    ref.watch(loggerProvider),
    ref.watch(feedbackRepositoryProvider),
  ),
);

final setPromptNotingUseCaseProvider = Provider<SetPromptNotingUseCase>(
  (ref) => SetPromptNotingUseCase(
    ref.watch(loggerProvider),
    ref.watch(feedbackRepositoryProvider),
  ),
);

final createFeedbackReportUseCaseProvider =
    Provider<CreateFeedbackReportUseCase>(
      (ref) => CreateFeedbackReportUseCase(
        ref.watch(loggerProvider),
        ref.watch(feedbackRepositoryProvider),
      ),
    );
