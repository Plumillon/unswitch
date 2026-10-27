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

final buildDailyReportsUseCaseProvider = Provider<BuildDailyReportsUseCase>(
  (ref) => BuildDailyReportsUseCase(
    ref.watch(loggerProvider),
    ref.watch(eventRepositoryProvider),
    ref.watch(fatigueRepositoryProvider),
    ref.watch(agentCapabilitiesRepositoryProvider),
    ref.watch(clockProvider),
  ),
);
