/// The first-run steps, in order.
enum WelcomeStep { welcome, connect, notifications, howToRead, ready }

class WelcomeState {
  /// Shown on first launch, instead of the tabs, until the person is done.
  final bool showing;

  final WelcomeStep step;

  /// Connecting is done, whatever it found.
  final bool connected;

  /// Null until asked: macOS answers once, later asks return that answer.
  final bool? notificationsAllowed;

  /// Null until sent; false when it could not be prepared.
  final bool? testSent;

  const WelcomeState({
    this.showing = false,
    this.step = WelcomeStep.welcome,
    this.connected = false,
    this.notificationsAllowed,
    this.testSent,
  });

  WelcomeState copyWith({
    bool? showing,
    WelcomeStep? step,
    bool? connected,
    bool? notificationsAllowed,
    bool? testSent,
  }) => WelcomeState(
    showing: showing ?? this.showing,
    step: step ?? this.step,
    connected: connected ?? this.connected,
    notificationsAllowed: notificationsAllowed ?? this.notificationsAllowed,
    testSent: testSent ?? this.testSent,
  );
}
