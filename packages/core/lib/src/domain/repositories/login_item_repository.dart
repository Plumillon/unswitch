/// Whether the app opens by itself when the person logs in.
abstract class LoginItemRepository {
  /// False where the system has no login items the app can manage.
  bool get isSupported;

  bool get isEnabled;

  /// Returns whether the change took effect: the system can refuse it, or
  /// wait for the person to approve it in its settings.
  bool setEnabled(bool enabled);
}
