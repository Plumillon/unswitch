import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The lines an agent added to its transcript since the last read, one
/// cursor per transcript kept in the data folder. A transcript seen for the
/// first time is read from its end: its history is not counted.
///
/// A read holds a lock until [TranscriptRead.commit]: hooks running at the
/// same time never get the same lines, and the cursor moves only once the
/// caller stored what it read. A process that dies before committing loses
/// nothing: the system releases its lock and the next read returns the same
/// lines again.
class TranscriptDataSource {
  static const String cursorsFile = 'transcript-cursors.json';
  static const String _lockFile = 'transcript-cursors.lock';

  final Directory _folder;

  TranscriptDataSource(this._folder);

  /// File locks are per process: reads within one process also wait their
  /// turn here.
  static Future<void> _inProcess = Future.value();

  /// Complete lines only: a line still being written waits for the next read.
  /// The caller must [TranscriptRead.commit] or [TranscriptRead.release].
  Future<TranscriptRead> readNewLines(String path) async {
    final previous = _inProcess;
    final turn = Completer<void>();
    _inProcess = turn.future;
    await previous;
    final read = _read(path, turn.complete);
    if (read.lines.isEmpty) read.release();
    return read;
  }

  TranscriptRead _read(String path, void Function() done) {
    final transcript = File(path);
    if (!transcript.existsSync()) return TranscriptRead._done(done);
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
        lock.closeSync();
        return TranscriptRead._done(done);
      }
      final reader = transcript.openSync();
      final List<int> bytes;
      try {
        reader.setPositionSync(from);
        bytes = reader.readSync(length - from);
      } finally {
        reader.closeSync();
      }
      final end = bytes.lastIndexOf(0x0A);
      if (end < 0) {
        lock.closeSync();
        return TranscriptRead._done(done);
      }
      return TranscriptRead._(
        const LineSplitter()
            .convert(utf8.decode(bytes.sublist(0, end), allowMalformed: true))
            .where((line) => line.isNotEmpty)
            .toList(),
        () {
          cursors[path] = from + end + 1;
          _writeCursors(cursors);
        },
        () {
          lock.closeSync();
          done();
        },
      );
    } on FileSystemException {
      lock.closeSync();
      return TranscriptRead._done(done);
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

/// Lines read from a transcript, the lock still held.
class TranscriptRead {
  /// Nothing read: only lets the next read in.
  TranscriptRead._done(void Function() done)
    : lines = const [],
      _commit = (() {}),
      _release = done;

  final List<String> lines;
  final void Function() _commit;
  final void Function() _release;
  bool _done = false;

  TranscriptRead._(this.lines, this._commit, this._release);

  /// Moves the cursor past [lines], then releases the lock.
  void commit() {
    if (_done) return;
    _done = true;
    try {
      _commit();
    } finally {
      _release();
    }
  }

  /// Releases the lock without moving the cursor: the lines come again.
  void release() {
    if (_done) return;
    _done = true;
    _release();
  }
}
