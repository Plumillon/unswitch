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
}
