/// Implemented by the outer layer, so use cases stay testable with a fixed time.
abstract class Clock {
  DateTime now();
}
