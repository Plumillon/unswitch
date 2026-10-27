import 'dart:convert';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/shown_warning_entity.dart';

/// One `warnings.jsonl` line ↔ one shown warning.
class ShownWarningMapper implements Mapper<String, ShownWarningEntity> {
  const ShownWarningMapper();

  /// Throws [FormatException] on a line it cannot read.
  @override
  ShownWarningEntity mapFrom(String from) {
    final json = jsonDecode(from);
    if (json is! Map<String, Object?> ||
        json['ts'] is! String ||
        json['session_key'] is! String) {
      throw const FormatException('Invalid warning record');
    }
    final kind = WarningKind.values
        .where((k) => k.name == json['kind'])
        .firstOrNull;
    if (kind == null) throw const FormatException('Unknown warning kind');
    return ShownWarningEntity(
      at: DateTime.parse(json['ts'] as String).toUtc(),
      kind: kind,
      sessionKey: json['session_key'] as String,
    );
  }

  @override
  String mapTo(ShownWarningEntity to) => jsonEncode({
    'ts': to.at.toUtc().toIso8601String(),
    'kind': to.kind.name,
    'session_key': to.sessionKey,
  });
}
