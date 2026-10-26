import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../presentation/app_logger.dart';

final loggerProvider = Provider<Logger>((ref) => AppLogger());
