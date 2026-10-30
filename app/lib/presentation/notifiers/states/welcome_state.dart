class WelcomeState {
  /// Shown on first launch, instead of the tabs, until the person is done.
  final bool showing;

  /// Set up was clicked and connecting is done: the explanation shows,
  /// whether or not macOS has answered about notifications yet.
  final bool connected;

  /// Null until asked: macOS answers once, later asks return that answer.
  final bool? notificationsAllowed;

  /// Null until sent; false when it could not be prepared.
  final bool? testSent;

  const WelcomeState({
    this.showing = false,
    this.connected = false,
    this.notificationsAllowed,
    this.testSent,
  });

  WelcomeState copyWith({
    bool? showing,
    bool? connected,
    bool? notificationsAllowed,
    bool? testSent,
  }) => WelcomeState(
    showing: showing ?? this.showing,
    connected: connected ?? this.connected,
    notificationsAllowed: notificationsAllowed ?? this.notificationsAllowed,
    testSent: testSent ?? this.testSent,
  );
}
