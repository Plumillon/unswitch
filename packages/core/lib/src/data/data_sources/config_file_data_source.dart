import 'dart:convert';
import 'dart:io';

/// Other programs' JSON configuration files, anywhere on disk.
class ConfigFileDataSource {
  /// Whether the folder that holds [path] exists.
  bool folderExists(String path) => File(path).parent.existsSync();

  /// Null when the file does not exist. Throws [FormatException] when it
  /// exists but is not a JSON object.
  Map<String, Object?>? read(String path) {
    final file = File(path);
    if (!file.existsSync()) return null;
    final json = jsonDecode(file.readAsStringSync());
    if (json is! Map<String, Object?>) {
      throw const FormatException('Not a JSON object');
    }
    return json;
  }

  /// Writes atomically: a reader sees the old file or the new one, never half
  /// of it. Before the first change, keeps the original as `<path>.unswitch-backup`.
  void write(String path, Map<String, Object?> json) {
    final file = File(path);
    final backup = File('$path.unswitch-backup');
    if (file.existsSync() && !backup.existsSync()) file.copySync(backup.path);
    file.parent.createSync(recursive: true);
    final temporary = File('$path.unswitch-tmp');
    temporary.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(json)}\n',
      flush: true,
    );
    temporary.renameSync(path);
  }
}
