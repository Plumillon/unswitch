import 'dart:io';

import '../../di/injector.dart';
import '../formatters/load_formatter.dart';

/// `unswitch load`: the live load indicator now.
class LoadCommand {
  Future<int> run(List<String> arguments) async {
    try {
      final load = await Injector().getCurrentLoadUseCase().execute(
        param: null,
      );
      stdout.write(const LoadFormatter().summary(load));
      return 0;
    } catch (_) {
      return 1;
    }
  }
}
