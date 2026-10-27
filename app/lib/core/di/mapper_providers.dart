import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_adapters/unswitch_adapters.dart';
import 'package:unswitch_core/data.dart';

final loadSettingsMapperProvider = Provider<LoadSettingsMapper>(
  (ref) => const LoadSettingsMapper(),
);

final fatigueEntryMapperProvider = Provider<FatigueEntryMapper>(
  (ref) => const FatigueEntryMapper(),
);

final agentEventMapperProvider = Provider<AgentEventMapper>(
  (ref) => const AgentEventMapper(),
);

/// How Unswitch connects to each agent that supports it.
final agentConnectorsProvider = Provider<List<AgentConnector>>(
  (ref) => registeredConnectors,
);

/// Adapters are the mappers of each agent's native format.
final agentAdaptersProvider = Provider<List<AgentAdapter>>(
  (ref) => registeredAdapters,
);

final warningTimeMapperProvider = Provider<WarningTimeMapper>(
  (ref) => const WarningTimeMapper(),
);
