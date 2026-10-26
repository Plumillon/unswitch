import 'event_type.dart';

enum DataQuality { complete, partial }

/// A metric value and whether every active agent could contribute to it.
///
/// [value] is null when there was nothing to measure. When [quality] is
/// [DataQuality.partial], the value was computed without [excludedAgents].
class MetricResultEntity<T> {
  final T? value;
  final DataQuality quality;
  final List<String> excludedAgents;

  const MetricResultEntity({
    required this.value,
    required this.quality,
    this.excludedAgents = const [],
  });

  const MetricResultEntity.complete(this.value)
    : quality = DataQuality.complete,
      excludedAgents = const [];
}

/// The canonical events a metric needs from an agent: every event in [all]
/// and at least one in [any] (when [any] is not empty).
class MetricRequirement {
  final Set<EventType> all;
  final Set<EventType> any;

  const MetricRequirement({this.all = const {}, this.any = const {}});

  bool isMetBy(Set<EventType> emits) =>
      emits.containsAll(all) && (any.isEmpty || any.any(emits.contains));
}

class LatencyEntity {
  final Duration median;
  final Duration p90;
  final int samples;

  const LatencyEntity({
    required this.median,
    required this.p90,
    required this.samples,
  });
}

class ConcurrencyEntity {
  final int max;
  final double average;

  const ConcurrencyEntity({required this.max, required this.average});
}
