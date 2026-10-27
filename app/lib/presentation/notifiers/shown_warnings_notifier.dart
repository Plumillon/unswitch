import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';

final shownWarningsNotifierProvider =
    NotifierProvider<ShownWarningsNotifier, ShownWarningEntity?>(
      ShownWarningsNotifier.new,
    );

/// The last warning that reached a chat while the app runs.
class ShownWarningsNotifier extends Notifier<ShownWarningEntity?> {
  @override
  ShownWarningEntity? build() {
    final subscription = ref
        .watch(watchShownWarningsUseCaseProvider)
        .execute(param: null)
        .listen((warning) => state = warning, onError: (_) {});
    ref.onDispose(subscription.cancel);
    return null;
  }
}
