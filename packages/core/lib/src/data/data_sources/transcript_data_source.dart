import 'dart:convert';
import 'dart:io';

/// The lines an agent added to its transcript since the last read, one
/// cursor per transcript kept in the data folder. Under a lock, so hooks
/// running at the same time never return a line twice. A transcript seen
/// for the first time is read from its end: its history is not counted.
class TranscriptDataSource {
  static const String cursorsFile = 'transcript-cursors.json';
  static const String _lockFile = 'transcript-cursors.lock';

  final Directory _folder;

  TranscriptDataSource(this._folder);

  /// Complete lines only: a line still being written waits for the next read.
  List<String> readNewLines(String path) {
    final transcript = File(path);
    if (!transcript.existsSync()) return const [];
    _folder.createSync(recursive: true);
    final lock = File('${_folder.path}/$_lockFile')
        .openSync(mode: FileMode.append);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      final cursors = _readCursors();
      final length = transcript.lengthSync();
      final from = cursors[path];
      if (from == null || from > length) {
        // First sight, or the file was replaced: start from now.
        cursors[path] = length;
        _writeCursors(cursors);
        return const [];
      }
      if (from == length) return const [];
      final reader = transcript.openSync();
      final List<int> bytes;
      try {
        reader.setPositionSync(from);
        bytes = reader.readSync(length - from);
      } finally {
        reader.closeSync();
      }
      final end = bytes.lastIndexOf(0x0A);
      if (end < 0) return const [];
      cursors[path] = from + end + 1;
      _writeCursors(cursors);
      return const LineSplitter()
          .convert(utf8.decode(bytes.sublist(0, end), allowMalformed: true))
          .where((line) => line.isNotEmpty)
          .toList();
    } on FileSystemException {
      return const [];
    } finally {
      lock.closeSync();
    }
  }

  Map<String, int> _readCursors() {
    final file = File('${_folder.path}/$cursorsFile');
    if (!file.existsSync()) return {};
    try {
      final json = jsonDecode(file.readAsStringSync());
      if (json is! Map) return {};
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (key is String && value is int) key: value,
      };
    } on FormatException {
      return {};
    }
  }

  void _writeCursors(Map<String, int> cursors) {
    final file = File('${_folder.path}/$cursorsFile');
    final temporary = File('${file.path}.tmp');
    temporary.writeAsStringSync(jsonEncode(cursors));
    temporary.renameSync(file.path);
  }
}
