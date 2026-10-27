import 'dart:convert';
import 'dart:io';

/// Other programs' JSON configuration files, anywhere on disk.
class ConfigFileDataSource {
  /// Whether [path] is an existing file.
  bool fileExists(String path) => File(path).existsSync();

  /// Whether the folder that holds [path] exists.
  bool folderExists(String path) => File(path).parent.existsSync();

  /// Existing folders matching [pattern], where `*` matches one whole path
  /// segment. Sorted, so results are stable.
  List<String> expandFolders(String pattern) {
    final segments = pattern.split('/');
    var found = <String>[segments.first.isEmpty ? '/' : segments.first];
    for (final segment in segments.skip(1).where((s) => s.isNotEmpty)) {
      final next = <String>[];
      for (final base in found) {
        final prefix = base.endsWith('/') ? base : '$base/';
        if (segment != '*') {
          if (Directory('$prefix$segment').existsSync()) {
            next.add('$prefix$segment');
          }
          continue;
        }
        final directory = Directory(base);
        if (!directory.existsSync()) continue;
        try {
          next.addAll([
            for (final entry in directory.listSync(followLinks: false))
              if (entry is Directory) entry.path,
          ]);
        } on FileSystemException {
          // An unreadable folder holds nothing we can connect.
        }
      }
      found = next;
    }
    return found..sort();
  }

  /// Whether [folder] holds any of [names].
  bool containsAny(String folder, List<String> names) => names.any(
    (name) =>
        FileSystemEntity.typeSync('$folder/$name') !=
        FileSystemEntityType.notFound,
  );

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
