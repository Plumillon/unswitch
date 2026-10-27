/// A test of the chat warning the person asked for: shown once in every
/// session that sends a prompt within [lifetime] of [requestedAt].
class TestWarningEntity {
  static const Duration lifetime = Duration(minutes: 10);

  final DateTime requestedAt;

  /// Sessions (session keys) that already showed it.
  final List<String> shownIn;

  const TestWarningEntity({required this.requestedAt, this.shownIn = const []});

  bool isActiveAt(DateTime now) => now.difference(requestedAt) < lifetime;
}
