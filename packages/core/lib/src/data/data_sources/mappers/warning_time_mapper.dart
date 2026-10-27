import '../../../core/mappers/mapper.dart';

/// The `last-warning` file ↔ when the person was last warned.
class WarningTimeMapper implements Mapper<String, DateTime> {
  const WarningTimeMapper();

  /// Throws [FormatException] on content it cannot read.
  @override
  DateTime mapFrom(String from) => DateTime.parse(from.trim()).toUtc();

  @override
  String mapTo(DateTime to) => '${to.toUtc().toIso8601String()}\n';
}
