import AppKit
import BasaltApp
import __NAME__Kit

/// Builds the model from the real adapters, opens the windows of the last run and saves before the app quits.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  let windows = WindowCoordinator()
  let session: Session
  let model: ItemsModel

  override init() {
    session = Session(defaults: .standard)
    let folder = Bundle.main.bundleIdentifier ?? "__BUNDLE_ID__"
    let file = URL.applicationSupportDirectory.appending(path: folder).appending(path: "items.json")
    model = ItemsModel(store: FileItemStore(file: file), session: session)
    super.init()
  }

  func open(_ window: AppWindow) {
    windows.open(id: window.rawValue)
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    for window in session.openWindows { open(window) }
    Task { await model.load() }
  }

  /// The app was started again, or its Dock icon was clicked, while it runs.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
    if !hasVisibleWindows { open(.main) }
    return false
  }

  func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
    // Quitting closes the windows, which must not count as the user closing them.
    session.isFrozen = true
    Task {
      let quits = await model.flush() || confirmsLoss()
      session.isFrozen = quits
      sender.reply(toApplicationShouldTerminate: quits)
    }
    return .terminateLater
  }

  private func confirmsLoss() -> Bool {
    let alert = NSAlert()
    alert.messageText = "Some changes are not saved."
    alert.informativeText = "Items with a warning in the list could not be saved. Quit and lose those changes?"
    alert.addButton(withTitle: "Cancel")
    alert.addButton(withTitle: "Quit Anyway").hasDestructiveAction = true
    return alert.runModal() == .alertSecondButtonReturn
  }
}
