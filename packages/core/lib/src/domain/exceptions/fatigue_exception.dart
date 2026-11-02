sealed class FatigueException implements Exception {
  const FatigueException();
}

class OutOfRangeFatigueException extends FatigueException {
  final int score;

  const OutOfRangeFatigueException(this.score);

  @override
  String toString() => 'OutOfRangeFatigueException($score)';
}

/// A score for a day that has not come yet.
class FutureDayFatigueException extends FatigueException {
  final DateTime day;

  const FutureDayFatigueException(this.day);

  @override
  String toString() => 'FutureDayFatigueException($day)';
}
