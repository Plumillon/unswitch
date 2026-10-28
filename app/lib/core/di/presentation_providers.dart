import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presentation/notifications/system_notifications.dart';

/// Presentation services: platform bridges the UI talks to, never data.
final systemNotificationsProvider = Provider<SystemNotifications>(
  (ref) => const SystemNotifications(),
);
