import 'dart:convert';

import '../../../core/mappers/mapper.dart';

/// `connections.json` ↔ the configuration folders the person added by hand.
class ConnectionFoldersMapper implements Mapper<String, List<String>> {
  static const int schemaVersion = 1;

  const ConnectionFoldersMapper();

  /// Throws [FormatException] on content it cannot read.
  @override
  List<String> mapFrom(String from) {
    final json = jsonDecode(from);
    final folders = json is Map<String, Object?> ? json['extra_folders'] : null;
    if (folders is! List) throw const FormatException('No extra_folders list');
    return [
      for (final folder in folders)
        if (folder is String) folder,
    ];
  }

  @override
  String mapTo(List<String> to) =>
      '${const JsonEncoder.withIndent('  ').convert({'schema_version': schemaVersion, 'extra_folders': to})}\n';
}
