class FeedbackState {
  /// Null until known: whether prompts are being noted for the report.
  final bool? noting;
  final bool busy;

  /// Where the last report was saved; null before one is made.
  final String? savedPath;
  final bool failed;

  const FeedbackState({
    this.noting,
    this.busy = false,
    this.savedPath,
    this.failed = false,
  });

  FeedbackState copyWith({
    bool? noting,
    bool? busy,
    String? savedPath,
    bool? failed,
  }) => FeedbackState(
    noting: noting ?? this.noting,
    busy: busy ?? this.busy,
    savedPath: savedPath ?? this.savedPath,
    failed: failed ?? this.failed,
  );
}
