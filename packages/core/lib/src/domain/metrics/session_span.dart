import '../entities/agent_event_entity.dart';
import '../entities/event_type.dart';

/// A session over time: either the part seen in events (first to last event,
/// [spansOf]) or the time it stays open ([openSpansOf]).
class SessionSpan {
  static const Duration window = Duration(minutes: 10);

  final String sessionKey;
  final String agent;
  final DateTime start;
  final DateTime end;

  const SessionSpan({
    required this.sessionKey,
    required this.agent,
    required this.start,
    required this.end,
  });

  /// Indexes of the fixed 10-minute windows (counted from the epoch) this span touches.
  Iterable<int> get windows sync* {
    final first = windowOf(start);
    final last = windowOf(end);
    for (var index = first; index <= last; index++) {
      yield index;
    }
  }

  static int windowOf(DateTime time) =>
      time.millisecondsSinceEpoch ~/ window.inMilliseconds;

  static List<SessionSpan> spansOf(Iterable<AgentEventEntity> events) {
    final byKey = <String, SessionSpan>{};
    for (final event in events) {
      final span = byKey[event.sessionKey];
      if (span == null) {
        byKey[event.sessionKey] = SessionSpan(
          sessionKey: event.sessionKey,
          agent: event.agent,
          start: event.timestamp,
          end: event.timestamp,
        );
      } else {
        byKey[event.sessionKey] = SessionSpan(
          sessionKey: span.sessionKey,
          agent: span.agent,
          start: event.timestamp.isBefore(span.start)
              ? event.timestamp
              : span.start,
          end: event.timestamp.isAfter(span.end) ? event.timestamp : span.end,
        );
      }
    }
    return byKey.values.toList();
  }

  /// Each session from its first event until it ends: its `session.end`, or,
  /// without one, [staleAfter] after its last event, never later than [now].
  /// Same rule as the live count of open sessions.
  static List<SessionSpan> openSpansOf(
    Iterable<AgentEventEntity> events, {
    required DateTime now,
    required Duration staleAfter,
  }) {
    final bySession = <String, List<AgentEventEntity>>{};
    for (final event in events) {
      bySession.putIfAbsent(event.sessionKey, () => []).add(event);
    }
    return [
      for (final sessionEvents in bySession.values)
        _openSpan(
          sessionEvents..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
          now,
          staleAfter,
        ),
    ];
  }

  static SessionSpan _openSpan(
    List<AgentEventEntity> sorted,
    DateTime now,
    Duration staleAfter,
  ) {
    final first = sorted.first;
    final last = sorted.last;
    var end = last.timestamp;
    if (last.type != EventType.sessionEnd) {
      final stale = last.timestamp.add(staleAfter);
      final open = stale.isBefore(now) ? stale : now;
      if (open.isAfter(end)) end = open;
    }
    return SessionSpan(
      sessionKey: first.sessionKey,
      agent: first.agent,
      start: first.timestamp,
      end: end,
    );
  }

  /// This span within [from] (inclusive) and [to] (exclusive), or null when
  /// they do not overlap.
  SessionSpan? clip(DateTime from, DateTime to) {
    final clippedStart = start.isBefore(from) ? from : start;
    final last = to.subtract(const Duration(milliseconds: 1));
    final clippedEnd = end.isAfter(last) ? last : end;
    if (clippedEnd.isBefore(clippedStart)) return null;
    return SessionSpan(
      sessionKey: sessionKey,
      agent: agent,
      start: clippedStart,
      end: clippedEnd,
    );
  }

  /// Total time covered by at least one span, counted in whole windows.
  static Duration activeTimeOf(Iterable<SessionSpan> spans) {
    final windows = {for (final span in spans) ...span.windows};
    return window * windows.length;
  }
}
