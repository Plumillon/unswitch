import 'dart:io';

import 'package:args/args.dart';

import '../../di/injector.dart';
import '../formatters/report_table_formatter.dart';

/// `unswitch report [--days N] [--by-agent]`.
class ReportCommand {
  final ArgParser _parser = ArgParser()
    ..addOption('days', defaultsTo: '7', help: 'Days to show, today included.')
    ..addFlag('by-agent', negatable: false, help: 'Add one row per agent.');

  Future<int> run(List<String> arguments) async {
    final ArgResults options;
    try {
      options = _parser.parse(arguments);
    } on FormatException catch (error) {
      stderr.writeln('${error.message}\n${_parser.usage}');
      return 64;
    }
    final days = int.tryParse(options.option('days')!);
    if (days == null || days < 1) {
      stderr.writeln('--days must be a whole number of at least 1.');
      return 64;
    }
    try {
      final reports = await Injector().buildDailyReportsUseCase().execute(
        param: days,
      );
      stdout.write(
        const ReportTableFormatter().format(
          reports,
          byAgent: options.flag('by-agent'),
        ),
      );
      return 0;
    } catch (_) {
      return 1;
    }
  }
}
