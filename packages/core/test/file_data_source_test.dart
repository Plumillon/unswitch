import 'dart:io';

import 'package:unswitch_core/data.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;

  setUp(() => folder = tempDataFolder());
  tearDown(() => folder.deleteSync(recursive: true));

  test('skips a last line that is still being written', () {
    File('${folder.path}/f.jsonl').writeAsStringSync('one\ntwo\nthr');
    expect(FileDataSource(folder).readLines('f.jsonl'), ['one', 'two']);
  });

  test('a missing file reads as empty', () {
    expect(FileDataSource(folder).readLines('none.jsonl'), isEmpty);
  });

  test('appends whole lines', () {
    final files = FileDataSource(folder)
      ..appendLine('f.jsonl', 'one')
      ..appendLine('f.jsonl', 'two');
    expect(files.readLines('f.jsonl'), ['one', 'two']);
  });

  test(
    'watch emits existing lines, then appended ones, never a partial line',
    () async {
      final files = FileDataSource(folder)..appendLine('f.jsonl', 'one');
      final lines = <String>[];
      final subscription = files
          .watchLines('f.jsonl', pollInterval: const Duration(milliseconds: 50))
          .listen(lines.add);

      await Future<void>.delayed(const Duration(milliseconds: 100));
      File('${folder.path}/f.jsonl')
          .writeAsStringSync('tw', mode: FileMode.append);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(lines, ['one']);

      File('${folder.path}/f.jsonl')
          .writeAsStringSync('o\nthree\n', mode: FileMode.append);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(lines, ['one', 'two', 'three']);
      await subscription.cancel();
    },
  );

  test('watch starts before the folder exists', () async {
    final missing = Directory('${folder.path}/later');
    final lines = <String>[];
    final subscription = FileDataSource(missing)
        .watchLines('f.jsonl', pollInterval: const Duration(milliseconds: 50))
        .listen(lines.add);

    FileDataSource(missing).appendLine('f.jsonl', 'first');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(lines, ['first']);
    await subscription.cancel();
  });

  test(
    'reads lines backwards across chunks, skipping an unfinished last line',
    () {
      File('${folder.path}/f.jsonl').writeAsStringSync(
        '${[for (var i = 0; i < 50; i++) 'line $i'].join('\n')}\npart',
      );
      final lines = FileDataSource(folder)
          .readLinesBackward('f.jsonl', chunkSize: 7)
          .toList();
      expect(lines, [for (var i = 49; i >= 0; i--) 'line $i']);
    },
  );

  test('backwards: a file ending with a newline loses nothing', () {
    File('${folder.path}/f.jsonl').writeAsStringSync('a\nb\n');
    expect(FileDataSource(folder).readLinesBackward('f.jsonl').toList(), [
      'b',
      'a',
    ]);
  });

  test('backwards: a single unfinished line is not returned', () {
    File('${folder.path}/f.jsonl').writeAsStringSync('partial');
    expect(FileDataSource(folder).readLinesBackward('f.jsonl'), isEmpty);
  });
}
