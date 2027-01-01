#if os(macOS)
  import AppKit
  import SwiftUI

  /// Opens the windows of a menu-bar app and keeps its Dock icon honest: the app is a regular one (Dock, ⌘Tab) while a real
  /// window is open, and an accessory again when the last one closes.
  ///
  /// `openWindow` exists only inside SwiftUI, so a view that is there from the start, such as the menu bar label, hands it
  /// over with ``install(_:)``. What was asked for before that opens as soon as it arrives.
  @MainActor
  public final class WindowCoordinator {
    private let app: AppPort
    private var opener: ((String) -> Void)?
    private var queued: [String] = []

    public convenience init() {
      self.init(app: .live)
    }

    init(app: AppPort, center: NotificationCenter = .default) {
      self.app = app
      for name in [NSWindow.didBecomeMainNotification, NSApplication.didUnhideNotification] {
        center.addObserver(self, selector: #selector(windowsChanged), name: name, object: nil)
      }
      center.addObserver(self, selector: #selector(windowWillClose), name: NSWindow.willCloseNotification, object: nil)
    }

    /// Remembers `openWindow` and opens what was asked for before.
    public func install(_ openWindow: OpenWindowAction) {
      install { openWindow(id: $0) }
    }

    func install(opener: @escaping (String) -> Void) {
      self.opener = opener
      let waiting = queued
      queued = []
      for id in waiting { open(id: id) }
    }

    /// Opens the scene with this id and brings its window to the front, also out of the Dock.
    public func open(id: String) {
      guard let opener else {
        if !queued.contains(id) { queued.append(id) }
        return
      }
      let before = Set(app.windows().map(ObjectIdentifier.init))
      app.setPolicy(.regular)
      app.activate()
      opener(id)
      Task { await front(id, before: before) }
    }

    /// SwiftUI shows the window after `openWindow` has returned, so wait for it briefly.
    private func front(_ id: String, before: Set<ObjectIdentifier>) async {
      for _ in 0..<20 {
        if let window = app.windows().first(where: { Self.isOpen($0) && Self.shows($0, id: id, before: before) }) {
          if window.isMiniaturized { window.deminiaturize(nil) }
          window.orderFrontRegardless()
          window.makeKey()
          return
        }
        try? await Task.sleep(for: .milliseconds(50))
      }
      // No window came, so the Dock icon may have nothing to stand for.
      update()
    }

    /// SwiftUI names the window of a `Window` scene by its id and each window of a `WindowGroup` "<id>-AppWindow-<n>";
    /// opening a group makes a new window, so one from before is not the one asked for.
    static func shows(_ window: NSWindow, id: String, before: Set<ObjectIdentifier>) -> Bool {
      guard let name = window.identifier?.rawValue else { return false }
      if name == id { return true }
      return name.hasPrefix("\(id)-AppWindow-") && !before.contains(ObjectIdentifier(window))
    }

    private static func isOpen(_ window: NSWindow) -> Bool {
      window.isVisible || window.isMiniaturized
    }

    // MARK: The Dock rule

    /// What decides about a window, as plain values.
    struct WindowFacts: Equatable {
      var isVisible = false
      var isMinimised = false
      var isTitled = true
      var canBecomeMain = true
    }

    /// Regular while a titled window that can become main is open. A minimised one is open: it sits in the Dock. Popovers and
    /// floating panels cannot become main and do not count.
    static func policy(for windows: [WindowFacts]) -> NSApplication.ActivationPolicy {
      let hasWindow = windows.contains { ($0.isVisible || $0.isMinimised) && $0.isTitled && $0.canBecomeMain }
      return hasWindow ? .regular : .accessory
    }

    static func facts(_ window: NSWindow) -> WindowFacts {
      WindowFacts(
        isVisible: window.isVisible, isMinimised: window.isMiniaturized,
        isTitled: window.styleMask.contains(.titled),
        // AppKit says no for any window that is not on screen, so a minimised one is judged by its kind.
        canBecomeMain: window.isMiniaturized ? !(window is NSPanel) : window.canBecomeMain)
    }

    @objc private func windowsChanged(_ note: Notification) {
      update()
    }

    /// The window is still visible while it says that it will close.
    @objc private func windowWillClose(_ note: Notification) {
      update(closing: note.object as? NSWindow)
    }

    private func update(closing: NSWindow? = nil) {
      // The windows of a hidden app are off screen, not closed; the rule runs again when the app is shown.
      guard !app.isHidden() else { return }
      let wanted = Self.policy(for: app.windows().filter { $0 !== closing }.map(Self.facts))
      guard wanted != app.policy() else { return }
      app.setPolicy(wanted)
      if wanted == .regular { app.activate() }
    }
  }

  /// What the coordinator needs of `NSApp`, so a test changes no real app.
  @MainActor
  struct AppPort {
    var windows: () -> [NSWindow]
    var isHidden: () -> Bool
    var policy: () -> NSApplication.ActivationPolicy
    var setPolicy: (NSApplication.ActivationPolicy) -> Void
    var activate: () -> Void

    static var live: AppPort {
      AppPort(
        windows: { NSApplication.shared.windows },
        isHidden: { NSApplication.shared.isHidden },
        policy: { NSApplication.shared.activationPolicy() },
        setPolicy: { NSApplication.shared.setActivationPolicy($0) },
        activate: { bringForward(NSApplication.shared) })
    }

    /// After a menu bar panel was used by keyboard, `activate()` alone can leave another app in front, whether AppKit
    /// reports this one active or not (it does not when the app closed the panel first). Taking activation over from
    /// that app does bring this one forward.
    private static func bringForward(_ app: NSApplication) {
      app.activate()
      if let front = NSWorkspace.shared.frontmostApplication, front != .current {
        NSRunningApplication.current.activate(from: front)
      }
    }
  }
#endif
