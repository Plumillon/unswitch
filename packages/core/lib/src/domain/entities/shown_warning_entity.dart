enum WarningKind { overload, test }

/// A warning that reached a chat: when, which kind, in which session. The
/// app mirrors each one as a system notification, so it cannot be missed.
class ShownWarningEntity {
  final DateTime at;
  final WarningKind kind;
  final String sessionKey;

  const ShownWarningEntity({
    required this.at,
    required this.kind,
    required this.sessionKey,
  });
}
