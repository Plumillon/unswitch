import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../data/repositories/feedback_repository_impl.dart';
import '../../data/repositories/login_item_repository_impl.dart';
import 'clock_providers.dart';
import 'data_source_providers.dart';
import 'mapper_providers.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => EventRepositoryImpl(
    ref.watch(fileDataSourceProvider),
    ref.watch(agentEventMapperProvider),
  ),
);

final agentCapabilitiesRepositoryProvider =
    Provider<AgentCapabilitiesRepository>(
      (ref) =>
          AgentCapabilitiesRepositoryImpl(ref.watch(agentAdaptersProvider)),
    );

final loginItemRepositoryProvider = Provider<LoginItemRepository>(
  (ref) => LoginItemRepositoryImpl(ref.watch(loginItemDataSourceProvider)),
);

final loadSettingsRepositoryProvider = Provider<LoadSettingsRepository>(
  (ref) => LoadSettingsRepositoryImpl(
    ref.watch(fileDataSourceProvider),
    ref.watch(loadSettingsMapperProvider),
  ),
);

/// The app never answers a hook: only `canWarn` is used here.
final agentReplyRepositoryProvider = Provider<AgentReplyRepository>(
  (ref) => AgentReplyRepositoryImpl(
    StdoutDataSource(),
    ref.watch(agentAdaptersProvider),
  ),
);

final fatigueRepositoryProvider = Provider<FatigueRepository>(
  (ref) => FatigueRepositoryImpl(
    ref.watch(fileDataSourceProvider),
    ref.watch(fatigueEntryMapperProvider),
  ),
);

final agentConnectionRepositoryProvider = Provider<AgentConnectionRepository>(
  (ref) => AgentConnectionRepositoryImpl(
    ref.watch(configFileDataSourceProvider),
    ref.watch(agentConnectorsProvider),
    Platform.environment,
    ref.watch(fileDataSourceProvider),
  ),
);

final warningRepositoryProvider = Provider<WarningRepository>(
  (ref) => WarningRepositoryImpl(
    ref.watch(fileDataSourceProvider),
    ref.watch(warningTimeMapperProvider),
  ),
);

final feedbackRepositoryProvider = Provider<FeedbackRepository>(
  (ref) => FeedbackRepositoryImpl(
    ref.watch(systemDataSourceProvider),
    ref.watch(clockProvider),
  ),
);
