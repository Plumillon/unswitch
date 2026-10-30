import Cocoa
import FlutterMacOS
import UserNotifications

class MainFlutterWindow: NSWindow {
  /// Shown as the small panel under the menu-bar glyph, not as the window.
  private var isGlance = false
  /// When the panel last closed by losing focus: a click on the glyph
  /// closes it that way first, and must not reopen it.
  private var glanceHiddenAt = Date.distantPast

  /// The full window: title bar, traffic lights, its usual size, centred.
  private func showFull() {
    isGlance = false
    level = .normal
    titlebarAppearsTransparent = false
    titleVisibility = .visible
    for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      standardWindowButton(button)?.isHidden = false
    }
    styleMask.insert(.resizable)
    styleMask.remove(.fullSizeContentView)
    setContentSize(NSSize(width: 560, height: 800))
    center()
    NSApp.activate(ignoringOtherApps: true)
    makeKeyAndOrderFront(nil)
  }

  /// The panel: no visible title bar, right under the glyph, above windows.
  private func toggleGlance(width: CGFloat, height: CGFloat) {
    if isVisible && isGlance {
      orderOut(nil)
      return
    }
    if Date().timeIntervalSince(glanceHiddenAt) < 0.3 { return }
    isGlance = true
    level = .popUpMenu
    titlebarAppearsTransparent = true
    titleVisibility = .hidden
    for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
      standardWindowButton(button)?.isHidden = true
    }
    styleMask.remove(.resizable)
    styleMask.insert(.fullSizeContentView)
    setContentSize(NSSize(width: width, height: height))
    // The status item lives in this app's own NSStatusBarWindow.
    // Not placed yet right after launch (an empty frame): top right then.
    let glyph = NSApp.windows.first {
      String(describing: type(of: $0)) == "NSStatusBarWindow" && $0.frame.height > 0
    }?.frame
    let screen = (glyph.flatMap { frame in
      NSScreen.screens.first { $0.frame.contains(NSPoint(x: frame.midX, y: frame.midY)) }
    } ?? NSScreen.main)?.visibleFrame ?? .zero
    var origin = NSPoint(
      x: (glyph?.midX ?? screen.maxX) - frame.width / 2,
      y: (glyph?.minY ?? screen.maxY) - frame.height - 4)
    origin.x = min(max(origin.x, screen.minX + 8), screen.maxX - frame.width - 8)
    setFrameOrigin(origin)
    NSApp.activate(ignoringOtherApps: true)
    makeKeyAndOrderFront(nil)
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    self.setContentSize(NSSize(width: 560, height: 800))
    self.title = "Unswitch"
    self.isReleasedWhenClosed = false

    RegisterGeneratedPlugins(registry: flutterViewController)

    // The window is hidden at launch (menu-bar app); Dart shows it on demand.
    let channel = FlutterMethodChannel(
      name: "unswitch/window",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let window = self else { return result(nil) }
      switch call.method {
      case "show":
        window.showFull()
        result(nil)
      case "fitGlance":
        guard window.isGlance, let height = (call.arguments as? [String: Double])?["height"]
        else { return result(nil) }
        // Keeps the top edge where it is (under the glyph), within the screen.
        let top = window.frame.maxY
        let floor = (window.screen ?? NSScreen.main)?.visibleFrame.minY ?? 0
        let fitted = min(CGFloat(height), top - floor - 8)
        window.setFrame(
          NSRect(x: window.frame.minX, y: top - fitted, width: window.frame.width, height: fitted),
          display: true)
        result(nil)
      case "toggleGlance":
        let args = call.arguments as? [String: Double] ?? [:]
        window.toggleGlance(
          width: CGFloat(args["width"] ?? 400), height: CGFloat(args["height"] ?? 560))
        result(nil)
      case "hide":
        window.orderOut(nil)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // Like a popover: the panel closes as soon as focus goes elsewhere.
    NotificationCenter.default.addObserver(
      forName: NSWindow.didResignKeyNotification, object: self, queue: .main
    ) { [weak self] _ in
      guard let window = self, window.isGlance else { return }
      window.orderOut(nil)
      window.glanceHiddenAt = Date()
    }

    // System notifications for warnings (UserNotifications framework).
    let notifications = FlutterMethodChannel(
      name: "unswitch/notifications",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    notifications.setMethodCallHandler { call, result in
      let center = UNUserNotificationCenter.current()
      switch call.method {
      case "requestPermission":
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "show":
        guard let args = call.arguments as? [String: String] else { return result(false) }
        let content = UNMutableNotificationContent()
        content.title = args["title"] ?? "Unswitch"
        content.body = args["body"] ?? ""
        content.sound = .default
        let request = UNNotificationRequest(
          identifier: UUID().uuidString, content: content, trigger: nil)
        center.add(request) { error in
          DispatchQueue.main.async { result(error == nil) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    super.awakeFromNib()
  }
}
