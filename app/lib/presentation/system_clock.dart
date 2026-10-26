import 'package:unswitch_core/unswitch_core.dart';

class SystemClock implements Clock {
  @override
  DateTime now() => DateTime.now();
}
