import 'dart:io';

import 'package:test/test.dart';
import 'package:unswitch_core/data.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;
  late File transcript;
  late TranscriptDataSource source;

  setUp(() {
    folder = tempDataFolder();
    transcript = File('${folder.path}/session.jsonl')
      ..writeAsStringSync('old line\n');
    source = TranscriptDataSource(Directory('${folder.path}/data'));
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('first sight starts at the end: history is not read', () async {
    expect((await source.readNewLines(transcript.path)).lines, isEmpty);
    transcript.writeAsStringSync('new\n', mode: FileMode.append);
    final read = (await source.readNewLines(transcript.path));
    expect(read.lines, ['new']);
    read.commit();
  });

  test(
    'a read never committed comes again: a dying hook loses nothing',
    () async {
      (await source.readNewLines(transcript.path));
      transcript.writeAsStringSync('a\nb\n', mode: FileMode.append);

      // A hook that read, then failed to store (or died): nothing moved.
      (await source.readNewLines(transcript.path)).release();
      final again = (await source.readNewLines(transcript.path));
      expect(again.lines, ['a', 'b']);
      again.commit();

      // Committed: never read twice.
      final after = (await source.readNewLines(transcript.path));
      expect(after.lines, isEmpty);
      after.commit();
    },
  );

  test('a line still being written waits for the next read', () async {
    (await source.readNewLines(transcript.path));
    transcript.writeAsStringSync('done\nhalf', mode: FileMode.append);
    final first = (await source.readNewLines(transcript.path));
    expect(first.lines, ['done']);
    first.commit();
    transcript.writeAsStringSync(' written\n', mode: FileMode.append);
    final second = (await source.readNewLines(transcript.path));
    expect(second.lines, ['half written']);
    second.commit();
  });
}
