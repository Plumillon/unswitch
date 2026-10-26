sealed class AgentException implements Exception {
  const AgentException();
}

class UnknownAgentException extends AgentException {
  final String agent;

  const UnknownAgentException(this.agent);

  @override
  String toString() => 'UnknownAgentException($agent)';
}
