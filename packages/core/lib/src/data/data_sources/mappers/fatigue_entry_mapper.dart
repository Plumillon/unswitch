import 'dart:convert';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/fatigue_entry_entity.dart';

/// One `fatigue.jsonl` line ↔ one entry.
class FatigueEntryMapper implements Mapper<String, FatigueEntryEntity> {
  static const int schemaVersion = 1;

  const FatigueEntryMapper();

  /// Throws [FormatException] on a line it cannot read.
  @override
  FatigueEntryEntity mapFrom(String from) {
    final json = jsonDecode(from);
    if (json is! Map<String, Object?> ||
        json['ts'] is! String ||
        json['score'] is! num) {
      throw const FormatException('Invalid fatigue record');
    }
    return FatigueEntryEntity(
      timestamp: DateTime.parse(json['ts'] as String).toUtc(),
      score: (json['score'] as num).toInt(),
    );
  }

  @override
  String mapTo(FatigueEntryEntity to) => jsonEncode({
    'ts': DateTime.fromMillisecondsSinceEpoch(
      to.timestamp.millisecondsSinceEpoch,
      isUtc: true,
    ).toIso8601String(),
    'score': to.score,
    'schema_version': schemaVersion,
  });
}
