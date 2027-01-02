#if os(macOS)
  import AppKit
  import SwiftUI

  /// The AppKit side: the tooltip is a borderless child panel of the control's own window, so the window toolbar, a list or the popover
  /// cannot clip it, and it never takes the mouse or the keyboard. It fades in over ``fadeIn`` seconds unless Reduce Motion is on.
  @MainActor final class MacTooltipPanelStage: MacTooltipStage {
    static let fadeIn: TimeInterval = 0.12
    static let fadeOut: TimeInterval = 0.08

    private var panel: NSPanel?
    private var host: NSHostingView<ModifiedContent<MacTooltipView, TextScale>>?
    private weak var parent: NSWindow?
    private var removal: Task<Void, Never>?

    var now: Date { Date() }

    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    func schedule(after seconds: TimeInterval, _ work: @escaping @MainActor () -> Void) -> MacTooltipCancel {
      let task = Task { @MainActor in
        try? await Task.sleep(for: .seconds(seconds))
        guard !Task.isCancelled else { return }
        work()
      }
      return { task.cancel() }
    }

    func present(_ tooltip: MacTooltip, at anchor: MacTooltipAnchor, fadingIn: Bool) {
      guard let window = anchor.window else { return }
      removal?.cancel()
      removal = nil
      let panel = panel ?? makePanel()
      self.panel = panel
      let view = MacTooltipView(tooltip).modifier(TextScale(scale: anchor.textScale))
      let host: NSHostingView<ModifiedContent<MacTooltipView, TextScale>>
      if let existing = self.host {
        existing.rootView = view
        host = existing
      } else {
        host = NSHostingView(rootView: view)
        panel.contentView = host
        self.host = host
      }
      host.layoutSubtreeIfNeeded()
      let size = host.fittingSize
      if parent !== window {
        parent?.removeChildWindow(panel)
        window.addChildWindow(panel, ordered: .above)
        parent = window
      }
      panel.appearance = window.effectiveAppearance
      let visible = window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? .zero
      panel.setFrame(MacTooltipPlacement.frame(anchor: anchor.rect, size: size, visible: visible), display: true)
      let fades = fadingIn && !panel.isVisible && !reduceMotion
      // A zero-length group also stops a fade-out still running from a tooltip that just closed.
      NSAnimationContext.runAnimationGroup { context in
        context.duration = 0
        panel.animator().alphaValue = fades ? 0 : 1
      }
      panel.orderFront(nil)
      guard fades else { return }
      NSAnimationContext.runAnimationGroup { context in
        context.duration = Self.fadeIn
        panel.animator().alphaValue = 1
      }
    }

    func remove() {
      guard let panel, panel.isVisible else { return }
      removal?.cancel()
      guard !reduceMotion else {
        detach(panel)
        return
      }
      NSAnimationContext.runAnimationGroup { context in
        context.duration = Self.fadeOut
        panel.animator().alphaValue = 0
      }
      removal = Task { @MainActor [weak self] in
        try? await Task.sleep(for: .seconds(Self.fadeOut))
        guard !Task.isCancelled, let self else { return }
        self.detach(panel)
      }
    }

    func watchInput(_ onInput: @escaping @MainActor () -> Void) -> MacTooltipCancel {
      let watch = InputWatch()
      watch.monitor = NSEvent.addLocalMonitorForEvents(
        matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel, .keyDown]
      ) { event in
        MainActor.assumeIsolated { onInput() }
        return event
      }
      watch.observer = NotificationCenter.default.addObserver(
        forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
      ) { _ in
        MainActor.assumeIsolated { onInput() }
      }
      return { watch.stop() }
    }

    /// The two registrations of one watch, so the closure that ends it holds one main-actor object.
    private final class InputWatch {
      var monitor: Any?
      var observer: (any NSObjectProtocol)?

      func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let observer { NotificationCenter.default.removeObserver(observer) }
        monitor = nil
        observer = nil
      }
    }

    private func detach(_ panel: NSPanel) {
      parent?.removeChildWindow(panel)
      parent = nil
      panel.orderOut(nil)
    }

    private func makePanel() -> NSPanel {
      let panel = NSPanel(
        contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
      panel.isReleasedWhenClosed = false
      panel.isOpaque = false
      panel.backgroundColor = .clear
      panel.hasShadow = true
      panel.ignoresMouseEvents = true
      panel.hidesOnDeactivate = false
      panel.animationBehavior = .none
      panel.collectionBehavior = [.transient, .ignoresCycle]
      return panel
    }
  }

  /// The control's `macTextScale`, set again inside the panel.
  struct TextScale: ViewModifier {
    let scale: CGFloat

    func body(content: Content) -> some View { content.environment(\.macTextScale, scale) }
  }
#endif
