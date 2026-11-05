import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/agent_signal_entity.dart';
import '../dtos/native_signal_dto.dart';

/// Turns an adapter's output into a signal, replacing the working directory
/// with a short one-way hash so no path is ever stored.
class AgentSignalMapper
    implements FromMapper<NativeSignalDto, AgentSignalEntity> {
  static const String unknownProject = 'unknown';
  static const int _projectKeyLength = 16;

  const AgentSignalMapper();

  @override
  AgentSignalEntity mapFrom(NativeSignalDto from) => AgentSignalEntity(
    type: from.type,
    agent: from.agent,
    nativeSessionId: from.nativeSessionId,
    project: _projectKey(from.workingDirectory),
    adapterVersion: from.adapterVersion,
    timestamp: from.timestamp,
    recorded: from.recorded,
  );

  String _projectKey(String? workingDirectory) {
    if (workingDirectory == null || workingDirectory.isEmpty) {
      return unknownProject;
    }
    return sha256
        .convert(utf8.encode(workingDirectory))
        .toString()
        .substring(0, _projectKeyLength);
  }
}
