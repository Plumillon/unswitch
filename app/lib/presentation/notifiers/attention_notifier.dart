import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unswitch_core/unswitch_core.dart';

import '../../core/di/use_case_providers.dart';
import 'states/attention_state.dart';

final attentionNotifierProvider =
    NotifierProvider<AttentionNotifier, AttentionState>(AttentionNotifier.new);

class AttentionNotifier extends Notifier<AttentionState> {
  @override
  AttentionState build() {
    // A failed read keeps the last known state: the menu stays calm.
    final queue = ref
        .watch(watchWaitingQueueUseCaseProvider)
        .execute(param: SessionTracker.defaultStaleAfter)
        .listen((queue) => state = state.withQueue(queue), onError: (_) {});
    final pace = ref
        .watch(watchTodayPaceUseCaseProvider)
        .execute(param: SessionTracker.defaultStaleAfter)
        .listen((pace) => state = state.withPace(pace), onError: (_) {});
    final load = ref
        .watch(watchLoadUseCaseProvider)
        .execute(param: null)
        .listen((load) => state = state.withLoad(load), onError: (_) {});
    ref.onDispose(() {
      queue.cancel();
      pace.cancel();
      load.cancel();
    });
    return const AttentionState();
  }
}
