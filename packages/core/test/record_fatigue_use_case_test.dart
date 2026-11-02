import 'dart:io';

import 'package:unswitch_core/unswitch_core.dart';
import 'package:unswitch_core/data.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

void main() {
  late Directory folder;
  late FatigueRepositoryImpl repository;
  final now = DateTime.utc(2026, 10, 20, 18);
  late RecordFatigueUseCase record;
  late GetDailyFatigueUseCase daily;

  setUp(() {
    folder = tempDataFolder();
    repository = FatigueRepositoryImpl(
      FileDataSource(folder),
      const FatigueEntryMapper(),
    );
    record = RecordFatigueUseCase(SilentLogger(), repository, FixedClock(now));
    daily = GetDailyFatigueUseCase(SilentLogger(), repository, FixedClock(now));
  });
  tearDown(() => folder.deleteSync(recursive: true));

  test('records a score from 1 to 5, now', () async {
    await record.call(param: const RecordFatigueInput(3));
    expect(
      File('${folder.path}/fatigue.jsonl').readAsStringSync(),
      '{"ts":"2026-10-20T18:00:00.000Z","score":3,"schema_version":1}\n',
    );
  });

  test('rejects a score out of range, and a day not come yet', () {
    expect(
      record.call(param: const RecordFatigueInput(0)),
      throwsA(isA<OutOfRangeFatigueException>()),
    );
    expect(
      record.call(param: const RecordFatigueInput(6)),
      throwsA(isA<OutOfRangeFatigueException>()),
    );
    final today = DailyReportBuilder.dayOf(now);
    expect(
      record.call(
        param: RecordFatigueInput(
          3,
          day: DateTime(today.year, today.month, today.day + 1),
        ),
      ),
      throwsA(isA<FutureDayFatigueException>()),
    );
  });

  test(
    'a forgotten day, and corrections: the last one recorded wins',
    () async {
      final today = DailyReportBuilder.dayOf(now);
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final entry = await record.call(
        param: RecordFatigueInput(2, day: yesterday),
      );
      // At that day's last second, so it counts for that day.
      expect(DailyReportBuilder.dayOf(entry.timestamp), yesterday);
      await record.call(param: RecordFatigueInput(4, day: yesterday));
      await record.call(param: const RecordFatigueInput(3));
      await record.call(param: const RecordFatigueInput(5));

      expect(await daily.call(param: 3), [
        (today, 5),
        (yesterday, 4),
        (DateTime(today.year, today.month, today.day - 2), null),
      ]);

      // The daily report agrees.
      final report = const DailyReportBuilder().build(
        yesterday,
        const [],
        await repository.readAll(),
        const {},
        now: now,
      );
      expect(report.fatigue, 4);
    },
  );
}
