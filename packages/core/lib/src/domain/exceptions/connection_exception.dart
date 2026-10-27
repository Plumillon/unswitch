sealed class ConnectionException implements Exception {
  const ConnectionException();
}

/// The agent's configuration exists but cannot be read safely: it is left
/// untouched rather than overwritten.
class UnreadableConfigurationConnectionException extends ConnectionException {
  final String location;

  const UnreadableConfigurationConnectionException(this.location);

  @override
  String toString() => 'UnreadableConfigurationConnectionException($location)';
}
