import 'package:nativeapi/nativeapi.dart' show LaunchAtLogin;

/// The system's login items (on macOS, `SMAppService`), for this app.
class LoginItemDataSource {
  LaunchAtLogin? _launchAtLogin;

  LaunchAtLogin? get _item {
    if (!LaunchAtLogin.isSupported()) return null;
    return _launchAtLogin ??= LaunchAtLogin.create();
  }

  bool get isSupported => _item != null;

  bool get isEnabled => _item?.isEnabled ?? false;

  bool enable() => _item?.enable() ?? false;

  bool disable() => _item?.disable() ?? false;
}
