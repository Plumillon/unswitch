import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// The data folder on disk, holding append-only line files.
class FileDataSource {
  final Directory _root;

  static const String homeVariable = 'UNSWITCH_HOME';

  FileDataSource(this._root);

  /// `$UNSWITCH_HOME`, or `~/.unswitch`.
  static Directory defaultFolder(Map<String, String> environment) {
    final override = environment[homeVariable];
    if (override != null && override.isNotEmpty) return Directory(override);
    final home = environment['HOME'];
    if (home == null || home.isEmpty) {
      throw const FileSystemException('HOME is not set');
    }
    return Directory('$home/.unswitch');
  }

  /// Appends [line] with a single write under an exclusive lock, so concurrent
  /// writers never interleave and readers tailing the file see whole lines.
  void appendLine(String fileName, String line) {
    _root.createSync(recursive: true);
    final file = File('${_root.path}/$fileName')
        .openSync(mode: FileMode.append);
    try {
      file.lockSync(FileLock.blockingExclusive);
      file.writeFromSync(utf8.encode('$line\n'));
    } finally {
      file.closeSync();
    }
  }

  /// The whole file, or null when it does not exist.
  String? readText(String fileName) {
    final file = File('${_root.path}/$fileName');
    return file.existsSync() ? file.readAsStringSync() : null;
  }

  /// Replaces the file atomically: readers see the old content or the new.
  void writeText(String fileName, String content) {
    _root.createSync(recursive: true);
    final temporary = File('${_root.path}/$fileName.tmp');
    temporary.writeAsStringSync(content, flush: true);
    temporary.renameSync('${_root.path}/$fileName');
  }

  /// Complete lines, newest first, read backwards in [chunkSize] chunks: a
  /// caller that stops early never reads the rest of the file.
  Iterable<String> readLinesBackward(
    String fileName, {
    int chunkSize = 64 * 1024,
  }) sync* {
    final file = File('${_root.path}/$fileName');
    if (!file.existsSync()) return;
    final handle = file.openSync();
    try {
      var position = handle.lengthSync();
      var pending = <int>[];
      // What follows the last newline is empty or still being written.
      var skipNext = true;
      while (position > 0) {
        final start = position > chunkSize ? position - chunkSize : 0;
        handle.setPositionSync(start);
        pending = [...handle.readSync(position - start), ...pending];
        position = start;
        var end = pending.length;
        for (var i = pending.length - 1; i >= 0; i--) {
          if (pending[i] != 0x0A) continue;
          if (skipNext) {
            skipNext = false;
          } else if (end > i + 1) {
            final line = utf8.decode(
              pending.sublist(i + 1, end),
              allowMalformed: true,
            );
            if (line.trim().isNotEmpty) yield line;
          }
          end = i;
        }
        pending = pending.sublist(0, end);
      }
      // The first line of the file has no newline before it.
      if (!skipNext && pending.isNotEmpty) {
        final line = utf8.decode(pending, allowMalformed: true);
        if (line.trim().isNotEmpty) yield line;
      }
    } finally {
      handle.closeSync();
    }
  }

  /// The file's content (null when missing), then again each time it changes.
  Stream<String?> watchText(
    String fileName, {
    Duration pollInterval = const Duration(seconds: 2),
  }) {
    late final StreamController<String?> controller;
    StreamSubscription<FileSystemEvent>? folderEvents;
    Timer? timer;
    var first = true;
    String? last;

    void check() {
      final current = readText(fileName);
      if (!first && current == last) return;
      first = false;
      last = current;
      controller.add(current);
    }

    void watchFolder() {
      if (folderEvents != null || !_root.existsSync()) return;
      folderEvents = _root.watch().listen((_) => check());
    }

    controller = StreamController<String?>(
      onListen: () {
        check();
        watchFolder();
        timer = Timer.periodic(pollInterval, (_) {
          watchFolder();
          check();
        });
      },
      onCancel: () async {
        timer?.cancel();
        await folderEvents?.cancel();
      },
    );
    return controller.stream;
  }

  /// Creates an empty marker file at [relativePath] (folders included).
  void touch(String relativePath) {
    File('${_root.path}/$relativePath').createSync(recursive: true);
  }

  /// Deletes the marker file at [relativePath]; returns whether it existed.
  bool remove(String relativePath) {
    final file = File('${_root.path}/$relativePath');
    try {
      file.deleteSync();
      return true;
    } on PathNotFoundException {
      return false;
    }
  }

  /// Every complete line. Missing file reads as empty.
  List<String> readLines(String fileName) {
    final file = File('${_root.path}/$fileName');
    if (!file.existsSync()) return const [];
    final content = file.readAsStringSync();
    final lines = const LineSplitter().convert(content);
    // A line still being written has no trailing newline yet.
    if (lines.isNotEmpty && !content.endsWith('\n')) lines.removeLast();
    return lines.where((line) => line.trim().isNotEmpty).toList();
  }

  /// Every complete line, then each new one as it is appended.
  ///
  /// macOS file events can be late, coalesced or out of order, so an event
  /// only triggers a read from the last known offset, and [pollInterval]
  /// covers missed events and a folder that does not exist yet.
  Stream<String> watchLines(
    String fileName, {
    Duration pollInterval = const Duration(seconds: 2),
  }) {
    final file = File('${_root.path}/$fileName');
    var offset = 0;
    var partial = <int>[];
    late final StreamController<String> controller;
    StreamSubscription<FileSystemEvent>? folderEvents;
    Timer? timer;

    void readNew() {
      if (!file.existsSync()) return;
      final length = file.lengthSync();
      if (length < offset) {
        offset = 0;
        partial = [];
      }
      if (length == offset) return;
      final handle = file.openSync();
      final List<int> bytes;
      try {
        handle.setPositionSync(offset);
        bytes = handle.readSync(length - offset);
      } finally {
        handle.closeSync();
      }
      offset += bytes.length;
      partial.addAll(bytes);
      var start = 0;
      for (var i = 0; i < partial.length; i++) {
        if (partial[i] != 0x0A) continue;
        final line = utf8.decode(
          partial.sublist(start, i),
          allowMalformed: true,
        );
        if (line.trim().isNotEmpty) controller.add(line);
        start = i + 1;
      }
      partial = partial.sublist(start);
    }

    void watchFolder() {
      if (folderEvents != null || !_root.existsSync()) return;
      folderEvents = _root.watch().listen((_) => readNew());
    }

    controller = StreamController<String>(
      onListen: () {
        readNew();
        watchFolder();
        timer = Timer.periodic(pollInterval, (_) {
          watchFolder();
          readNew();
        });
      },
      onCancel: () async {
        timer?.cancel();
        await folderEvents?.cancel();
      },
    );
    return controller.stream;
  }
}
