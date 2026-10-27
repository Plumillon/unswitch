import 'dart:convert';

import '../../../core/mappers/mapper.dart';
import '../../../domain/entities/test_warning_entity.dart';

/// The `test-warning` file ↔ the test the person asked for.
class TestWarningMapper implements Mapper<String, TestWarningEntity> {
  const TestWarningMapper();

  /// Throws [FormatException] on content it cannot read.
  @override
  TestWarningEntity mapFrom(String from) {
    final json = jsonDecode(from);
    if (json is! Map<String, Object?> || json['requested_at'] is! String) {
      throw const FormatException('Invalid test warning');
    }
    final shown = json['shown_in'];
    return TestWarningEntity(
      requestedAt: DateTime.parse(json['requested_at'] as String).toUtc(),
      shownIn: shown is List
          ? [
              for (final s in shown)
                if (s is String) s,
            ]
          : const [],
    );
  }

  @override
  String mapTo(TestWarningEntity to) =>
      '${jsonEncode({'requested_at': to.requestedAt.toUtc().toIso8601String(), 'shown_in': to.shownIn})}\n';
}
