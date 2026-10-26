import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;
  late RecordFatigueUseCase useCase;

  setUp(() {
    folder = tempDataFolder();
    useCase = RecordFatigueUseCase(
      SilentLogger(),
      FatigueRepositoryImpl(FileDataSource(folder), const FatigueEntryMapper()),
      FixedClock(DateTime.utc(2026, 10, 20, 18)),
    );
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('records a score from 1 to 5', () async {
    await useCase.call(param: 3);
    expect(
      File('${folder.path}/fatigue.jsonl').readAsStringSync(),
      '{"ts":"2026-10-20T18:00:00.000Z","score":3,"schema_version":1}\n',
    );
  });

  test('rejects a score out of range', () {
    expect(useCase.call(param: 0), throwsA(isA<OutOfRangeFatigueException>()));
    expect(useCase.call(param: 6), throwsA(isA<OutOfRangeFatigueException>()));
  });
}
