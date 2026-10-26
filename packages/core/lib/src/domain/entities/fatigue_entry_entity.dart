class FatigueEntryEntity {
  static const int minScore = 1;
  static const int maxScore = 5;

  final DateTime timestamp;
  final int score;

  const FatigueEntryEntity({required this.timestamp, required this.score});
}
