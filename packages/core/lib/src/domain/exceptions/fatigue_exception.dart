sealed class FatigueException implements Exception {
  const FatigueException();
}

class OutOfRangeFatigueException extends FatigueException {
  final int score;

  const OutOfRangeFatigueException(this.score);

  @override
  String toString() => 'OutOfRangeFatigueException($score)';
}
