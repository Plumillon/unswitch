import 'package:unswitch_core/unswitch_core.dart';

/// What is waiting, how today is going, and the live load. Null until known.
class AttentionState {
  final WaitingQueueEntity? queue;
  final PaceEntity? pace;
  final LoadEntity? load;

  const AttentionState({this.queue, this.pace, this.load});

  AttentionState withQueue(WaitingQueueEntity queue) =>
      AttentionState(queue: queue, pace: pace, load: load);

  AttentionState withPace(PaceEntity pace) =>
      AttentionState(queue: queue, pace: pace, load: load);

  AttentionState withLoad(LoadEntity load) =>
      AttentionState(queue: queue, pace: pace, load: load);
}
