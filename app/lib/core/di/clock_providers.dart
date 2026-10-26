import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../presentation/system_clock.dart';

final clockProvider = Provider<Clock>((ref) => SystemClock());
