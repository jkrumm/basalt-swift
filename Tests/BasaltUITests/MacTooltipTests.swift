#if os(macOS)
  import AppKit
  import Foundation
  import SwiftUI
  import Testing

  @testable import BasaltCore

  /// A stage with a clock and timers the test moves by hand, and a log of what the coordinator asked the screen to do.
  @MainActor
  private final class FakeTipStage: MacTooltipStage {
    struct Timer {
      let id: Int
      let due: Date
      let work: @MainActor () -> Void
    }

    var now = Date(timeIntervalSince1970: 1_000)
    private var timers: [Timer] = []
    private var handlers: [Int: @MainActor () -> Void] = [:]
    private var nextID = 0
    private(set) var presented: [(tooltip: MacTooltip, fadingIn: Bool)] = []
    private(set) var removals = 0

    var isWatching: Bool { !handlers.isEmpty }

    func schedule(after seconds: TimeInterval, _ work: @escaping @MainActor () -> Void) -> MacTooltipCancel {
      nextID += 1
      let id = nextID
      timers.append(Timer(id: id, due: now.addingTimeInterval(seconds), work: work))
      return { [weak self] in self?.timers.removeAll { $0.id == id } }
    }

    func present(_ tooltip: MacTooltip, at anchor: MacTooltipAnchor, fadingIn: Bool) {
      presented.append((tooltip, fadingIn))
    }

    func remove() { removals += 1 }

    func watchInput(_ onInput: @escaping @MainActor () -> Void) -> MacTooltipCancel {
      nextID += 1
      let id = nextID
      handlers[id] = onInput
      return { [weak self] in self?.handlers[id] = nil }
    }

    /// Moves the clock, running each timer at the moment it is due.
    func advance(_ seconds: TimeInterval) {
      let end = now.addingTimeInterval(seconds)
      while let next = timers.filter({ $0.due <= end }).min(by: { $0.due < $1.due }) {
        timers.removeAll { $0.id == next.id }
        now = next.due
        next.work()
      }
      now = end
    }

    /// A click, a scroll or a key.
    func input() { for handler in Array(handlers.values) { handler() } }
  }

  @MainActor
  @Suite("Mac tooltips")
  struct MacTooltipTests {
    private let stage = FakeTipStage()
    private let coordinator: MacTooltipCoordinator
    private let first = UUID()
    private let second = UUID()

    init() { coordinator = MacTooltipCoordinator(stage: stage) }

    private func target(_ title: String, sentence: String = "Does a thing.") -> MacTooltipCoordinator.Target {
      MacTooltipCoordinator.Target(
        tooltip: MacTooltip(title, sentence),
        anchor: { MacTooltipAnchor(rect: CGRect(x: 100, y: 100, width: 30, height: 24)) })
    }

    @Test("a tooltip appears 400 ms after the pointer enters, not before")
    func delay() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.39)
      #expect(stage.presented.isEmpty)
      stage.advance(0.02)
      #expect(stage.presented.map(\.tooltip.title) == ["First"])
      #expect(stage.presented.first?.fadingIn == true)
      #expect(coordinator.shownID == first)
    }

    @Test("leaving before the delay shows nothing")
    func leavingCancels() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.2)
      coordinator.pointer(first, inside: false, target: target("First"))
      stage.advance(2)
      #expect(stage.presented.isEmpty)
      #expect(!stage.isWatching)
    }

    @Test("the next control's tooltip shows at once while one is open, and without a fade")
    func neighbourWhileOpen() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.5)
      coordinator.pointer(second, inside: true, target: target("Second"))
      #expect(stage.presented.map(\.tooltip.title) == ["First", "Second"])
      #expect(stage.presented.last?.fadingIn == false)
      #expect(coordinator.shownID == second)
    }

    @Test("the pointer moving on within the grace shows the next at once; later it waits again")
    func neighbourAfterClose() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.5)
      coordinator.pointer(first, inside: false, target: target("First"))
      #expect(stage.removals == 1)
      stage.advance(0.2)
      coordinator.pointer(second, inside: true, target: target("Second"))
      #expect(stage.presented.map(\.tooltip.title) == ["First", "Second"])
      #expect(stage.presented.last?.fadingIn == false)

      coordinator.pointer(second, inside: false, target: target("Second"))
      stage.advance(MacTooltipCoordinator.neighbourGrace + 0.01)
      coordinator.pointer(first, inside: true, target: target("First"))
      #expect(stage.presented.count == 2)
      stage.advance(MacTooltipCoordinator.delay + 0.01)
      #expect(stage.presented.count == 3)
      #expect(stage.presented.last?.fadingIn == true)
    }

    @Test("a click, scroll or key closes an open tooltip and it does not come back until the pointer re-enters")
    func dismissalWhileOpen() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.5)
      stage.input()
      #expect(stage.removals == 1)
      #expect(coordinator.shownID == nil)
      stage.advance(5)
      #expect(stage.presented.count == 1)
      #expect(!stage.isWatching)

      coordinator.pointer(first, inside: false, target: target("First"))
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(MacTooltipCoordinator.delay + 0.01)
      #expect(stage.presented.count == 2)
    }

    @Test("input before the delay cancels the tooltip that was about to show")
    func dismissalWhilePending() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.3)
      stage.input()
      stage.advance(5)
      #expect(stage.presented.isEmpty)
      #expect(!stage.isWatching)
    }

    @Test("keyboard focus shows the tooltip at once, and losing it hides it")
    func focus() {
      coordinator.focus(first, focused: true, target: target("First"))
      #expect(stage.presented.map(\.tooltip.title) == ["First"])
      coordinator.focus(first, focused: false, target: target("First"))
      #expect(stage.removals == 1)
      #expect(!stage.isWatching)
    }

    @Test("a control that disappears while its tooltip is up takes it down")
    func disappearing() {
      coordinator.pointer(first, inside: true, target: target("First"))
      stage.advance(0.5)
      coordinator.leave(first)
      #expect(stage.removals == 1)
      #expect(coordinator.shownID == nil)
    }

    @Test("a changed text is shown in place, without a fade")
    func refreshing() {
      coordinator.pointer(first, inside: true, target: target("First", sentence: "One"))
      stage.advance(0.5)
      coordinator.refresh(first, target: target("First", sentence: "Two"))
      #expect(stage.presented.map(\.tooltip.sentence) == ["One", "Two"])
      #expect(stage.presented.last?.fadingIn == false)
      coordinator.refresh(second, target: target("Second"))
      #expect(stage.presented.count == 2)
    }

    @Test("a text that changes before the delay has passed is the one shown")
    func refreshingWhilePending() {
      coordinator.pointer(first, inside: true, target: target("First", sentence: "One"))
      stage.advance(0.2)
      coordinator.refresh(first, target: target("First", sentence: "Two"))
      #expect(stage.presented.isEmpty)
      stage.advance(0.3)
      #expect(stage.presented.map(\.tooltip.sentence) == ["Two"])
    }

    @Test("a disabled control says why instead of what it does")
    func disabled() {
      let tooltip = MacTooltip("Send", "Sends the text.", shortcut: "↩", disabledBecause: "Type something first.")
      #expect(tooltip.explanation == "Type something first.")
      #expect(MacTooltip("Send", "Sends the text.").explanation == "Sends the text.")
      #expect(tooltip.accessibilityHint == "Type something first. (↩)")
      #expect(MacTooltip("Send", "Sends the text.").accessibilityHint == "Sends the text.")
    }
  }

  @Suite("Mac tooltip placement")
  struct MacTooltipPlacementTests {
    private let screen = CGRect(x: 0, y: 0, width: 1_000, height: 800)
    private let size = CGSize(width: 200, height: 60)

    @Test("it sits centred under the control")
    func below() {
      let anchor = CGRect(x: 400, y: 700, width: 30, height: 24)
      let frame = MacTooltipPlacement.frame(anchor: anchor, size: size, visible: screen)
      #expect(frame.midX == anchor.midX)
      #expect(frame.maxY == anchor.minY - MacTooltipPlacement.gap)
    }

    @Test("it flips above the control when there is no room below")
    func flips() {
      let anchor = CGRect(x: 400, y: 20, width: 30, height: 24)
      let frame = MacTooltipPlacement.frame(anchor: anchor, size: size, visible: screen)
      #expect(frame.minY == anchor.maxY + MacTooltipPlacement.gap)
    }

    @Test("it stays inside the screen at either edge")
    func clamps() {
      let left = MacTooltipPlacement.frame(
        anchor: CGRect(x: 0, y: 500, width: 20, height: 20), size: size, visible: screen)
      #expect(left.minX == MacTooltipPlacement.margin)
      let right = MacTooltipPlacement.frame(
        anchor: CGRect(x: 990, y: 500, width: 20, height: 20), size: size, visible: screen)
      #expect(right.maxX == screen.maxX - MacTooltipPlacement.margin)
    }
  }

  @MainActor
  @Suite("Mac tooltip face")
  struct MacTooltipViewTests {
    private func size(_ tooltip: MacTooltip) -> CGSize { NSHostingView(rootView: MacTooltipView(tooltip)).fittingSize }

    @Test("a short text keeps its own width, a long German one wraps at the cap")
    func width() {
      let short = size(MacTooltip("Send", "Sends it."))
      let long = size(
        MacTooltip(
          "Transkript kopieren",
          "Kopiert das gesamte Transkript, auch jede später angehängte Aufnahme, als reinen Text in die Zwischenablage.",
          shortcut: "⇧⌘C"))
      #expect(short.width < MacTooltipView.maxWidth)
      #expect(long.width == MacTooltipView.maxWidth)
      #expect(long.height > short.height)
    }
  }

  @MainActor
  @Suite("Mac tooltip panel")
  struct MacTooltipPanelTests {
    @Test("the panel is a child of the control's window, takes no mouse, and grows with the control's text scale")
    func present() throws {
      let window = NSWindow(
        contentRect: CGRect(x: 200, y: 200, width: 300, height: 200), styleMask: [.titled], backing: .buffered,
        defer: false)
      window.isReleasedWhenClosed = false
      defer { window.close() }
      let stage = MacTooltipPanelStage()
      let tooltip = MacTooltip("Send", "Sends it.")
      let rect = CGRect(x: 300, y: 300, width: 30, height: 24)

      stage.present(tooltip, at: MacTooltipAnchor(rect: rect, window: window), fadingIn: false)
      let panel = try #require(window.childWindows?.first)
      let plain = panel.frame.size
      #expect(panel.ignoresMouseEvents)
      #expect(!panel.canBecomeKey)

      stage.present(tooltip, at: MacTooltipAnchor(rect: rect, window: window, textScale: 1.5), fadingIn: false)
      #expect(panel.frame.height > plain.height)
    }
  }
#endif
