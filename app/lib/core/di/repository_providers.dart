import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../data/repositories/login_item_repository_impl.dart';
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
