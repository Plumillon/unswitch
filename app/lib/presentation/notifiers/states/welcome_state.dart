class WelcomeState {
  /// Shown on first launch, instead of the tabs, until the person is done.
  final bool showing;

  /// Null until asked: macOS answers once, later asks return that answer.
  final bool? notificationsAllowed;

  /// Null until sent; false when it could not be prepared.
  final bool? testSent;

  const WelcomeState({
    this.showing = false,
    this.notificationsAllowed,
    this.testSent,
  });

  WelcomeState copyWith({
    bool? showing,
    bool? notificationsAllowed,
    bool? testSent,
  }) => WelcomeState(
    showing: showing ?? this.showing,
    notificationsAllowed: notificationsAllowed ?? this.notificationsAllowed,
    testSent: testSent ?? this.testSent,
  );
}
