import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/data.dart';
import 'package:unswitch_core/unswitch_core.dart';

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
