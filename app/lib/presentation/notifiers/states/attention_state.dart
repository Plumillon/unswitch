import 'package:unswitch_core/unswitch_core.dart';

/// What is waiting and how today is going. Null until first known.
class AttentionState {
  final WaitingQueueEntity? queue;
  final PaceEntity? pace;

  const AttentionState({this.queue, this.pace});

  AttentionState withQueue(WaitingQueueEntity queue) =>
      AttentionState(queue: queue, pace: pace);

  AttentionState withPace(PaceEntity pace) =>
      AttentionState(queue: queue, pace: pace);
}
