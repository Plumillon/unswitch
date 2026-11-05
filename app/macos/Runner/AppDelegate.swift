import Cocoa
import FlutterMacOS
import UserNotifications

@main
class AppDelegate: FlutterAppDelegate, UNUserNotificationCenterDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    // Menu-bar only: the window loads (it starts the Flutter engine) but is
    // never shown until asked for.
    mainFlutterWindow?.orderOut(nil)
    UNUserNotificationCenter.current().delegate = self
    super.applicationDidFinishLaunching(notification)
  }

  // Opening Unswitch again (Finder, Spotlight) shows its window.
  override func applicationShouldHandleReopen(
    _ sender: NSApplication, hasVisibleWindows flag: Bool
  ) -> Bool {
    // Flutter's own handling first (it may tell plugins), then ours.
    _ = super.applicationShouldHandleReopen(sender, hasVisibleWindows: flag)
    (mainFlutterWindow as? MainFlutterWindow)?.reopened()
    return false
  }

  // A menu-bar app may not get the reopen above (checked 2026-11-03: it never
  // came). Becoming active with no window shown means the person opened it
  // again: the glyph and the menu show a window before activating.
  override func applicationDidBecomeActive(_ notification: Notification) {
    super.applicationDidBecomeActive(notification)
    guard let window = mainFlutterWindow as? MainFlutterWindow, !window.isVisible
    else { return }
    window.reopened()
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  // A warning must show even while Unswitch is the active app.
  func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    completionHandler([.banner, .sound, .list])
  }
}
