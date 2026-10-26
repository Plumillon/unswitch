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
