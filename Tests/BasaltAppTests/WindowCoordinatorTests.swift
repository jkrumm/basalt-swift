#if os(macOS)
  import AppKit
  import Testing

  @testable import BasaltApp

  @MainActor
  struct WindowCoordinatorTests {
    /// A window that says what the test wants and is never put on screen.
    private final class StubWindow: NSWindow {
      var shown = true
      var minimised = false
      private(set) var fronted = 0
      override var isVisible: Bool { shown && !minimised }
      override var isMiniaturized: Bool { minimised }
      override var canBecomeMain: Bool { isVisible }
      override func deminiaturize(_ sender: Any?) { minimised = false }
      override func orderFrontRegardless() { fronted += 1 }
      override func makeKey() {}
    }

    /// Stands in for the app, with a notification centre of its own.
    @MainActor
    private final class FakeApp {
      let center = NotificationCenter()
      var windows: [NSWindow] = []
      var policy = NSApplication.ActivationPolicy.accessory
      var isHidden = false

      func coordinator() -> WindowCoordinator {
        WindowCoordinator(
          app: AppPort(
            windows: { self.windows }, isHidden: { self.isHidden }, policy: { self.policy },
            setPolicy: { self.policy = $0 }, activate: {}), center: center)
      }

      func add(_ id: String) -> StubWindow {
        let window = StubWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.identifier = NSUserInterfaceItemIdentifier(id)
        windows.append(window)
        return window
      }
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
      for _ in 0..<100 where !condition() { try await Task.sleep(for: .milliseconds(20)) }
      #expect(condition())
    }

    @Test("Only a titled window that can become main counts, on screen or minimised")
    func rule() {
      typealias Facts = WindowCoordinator.WindowFacts
      #expect(WindowCoordinator.policy(for: []) == .accessory)
      #expect(WindowCoordinator.policy(for: [Facts(isVisible: true)]) == .regular)
      #expect(WindowCoordinator.policy(for: [Facts(isMinimised: true)]) == .regular)
      #expect(WindowCoordinator.policy(for: [Facts()]) == .accessory)
      #expect(WindowCoordinator.policy(for: [Facts(isVisible: true, isTitled: false)]) == .accessory)
      #expect(WindowCoordinator.policy(for: [Facts(isVisible: true, canBecomeMain: false)]) == .accessory)
    }

    @Test("Closing the last window makes the app an accessory")
    func closingLast() {
      let app = FakeApp()
      let window = app.add("main")
      let coordinator = app.coordinator()
      app.center.post(name: NSWindow.didBecomeMainNotification, object: window)
      #expect(app.policy == .regular)
      app.center.post(name: NSWindow.willCloseNotification, object: window)
      #expect(app.policy == .accessory)
      withExtendedLifetime(coordinator) {}
    }

    @Test("Closing a window keeps the app regular while another is minimised")
    func closingBesideMinimised() {
      let app = FakeApp()
      let window = app.add("main")
      app.add("settings").minimised = true
      app.policy = .regular
      let coordinator = app.coordinator()
      app.center.post(name: NSWindow.willCloseNotification, object: window)
      #expect(app.policy == .regular)
      withExtendedLifetime(coordinator) {}
    }

    @Test("A hidden app keeps its policy until it is shown again")
    func hidden() {
      let app = FakeApp()
      let window = app.add("main")
      window.shown = false
      app.policy = .regular
      app.isHidden = true
      let coordinator = app.coordinator()
      app.center.post(name: NSWindow.willCloseNotification, object: nil)
      #expect(app.policy == .regular)
      app.isHidden = false
      app.center.post(name: NSApplication.didUnhideNotification, object: nil)
      #expect(app.policy == .accessory)
      withExtendedLifetime(coordinator) {}
    }

    @Test("A window asked for before openWindow is there opens once it arrives, in front")
    func queued() async throws {
      let app = FakeApp()
      let coordinator = app.coordinator()
      coordinator.open(id: "settings")
      coordinator.open(id: "settings")
      #expect(app.policy == .accessory)
      var opened: [String] = []
      coordinator.install { id in
        opened.append(id)
        _ = app.add(id)
      }
      #expect(opened == ["settings"])
      #expect(app.policy == .regular)
      let window = try #require(app.windows.first as? StubWindow)
      try await waitUntil { window.fronted == 1 }
    }

    @Test("Opening a minimised window takes it out of the Dock")
    func minimised() async throws {
      let app = FakeApp()
      let window = app.add("main")
      window.minimised = true
      let coordinator = app.coordinator()
      coordinator.install { _ in }
      coordinator.open(id: "main")
      try await waitUntil { window.fronted == 1 }
      #expect(!window.minimised)
    }

    @Test("An id without a window leaves no Dock icon behind")
    func unknownID() async throws {
      let app = FakeApp()
      let coordinator = app.coordinator()
      coordinator.install { _ in }
      coordinator.open(id: "nothing")
      #expect(app.policy == .regular)
      try await waitUntil { app.policy == .accessory }
    }

    @Test("A new window of a group is the one asked for, not an older one")
    func group() {
      let app = FakeApp()
      let old = app.add("note-AppWindow-1")
      let new = app.add("note-AppWindow-2")
      let before: Set = [ObjectIdentifier(old)]
      #expect(!WindowCoordinator.shows(old, id: "note", before: before))
      #expect(WindowCoordinator.shows(new, id: "note", before: before))
      #expect(!WindowCoordinator.shows(new, id: "not", before: before))
    }
  }
#endif
