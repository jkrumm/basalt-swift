import SwiftUI

#if os(macOS)
  import AppKit
  import WebKit

  /// An event crossing the monitor's closure. Safe because AppKit calls a local monitor on the main thread and the box never leaves it.
  private struct EventBox: @unchecked Sendable {
    let event: NSEvent?
  }

  /// Lets the surrounding scroll view take vertical scrolling over an inline island.
  ///
  /// An inline island is as tall as its content, so it has nothing of its own to scroll, yet its `WKWebView` consumes every wheel and
  /// trackpad event that lands on it (the AppKit scroll view around it never sees one). This view sits behind the web view, takes no
  /// click, and watches the window's scroll events: a gesture that starts over the island and moves mostly vertically goes to the
  /// nearest enclosing `NSScrollView` instead (momentum included), a mostly horizontal one goes on to the page. The route is chosen
  /// when a gesture begins and kept until its momentum ends, so a swipe never changes hands half way.
  @available(macOS 26, *)
  @MainActor
  final class WebIslandScrollMarker: NSView {
    enum Route { case enclosing, page }

    private var monitor: Any?
    /// Where the running gesture (and its momentum) goes; `nil` between gestures.
    private(set) var route: Route?
    /// Hands an event to the enclosing scroll view. A test replaces it: AppKit's scroll view ignores an event that no window made.
    var deliver: (NSEvent, NSScrollView) -> Void = { event, scrollView in scrollView.scrollWheel(with: event) }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      removeMonitor()
      guard window != nil else { return }
      monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
        let incoming = EventBox(event: event)
        return MainActor.assumeIsolated {
          guard let self, let window = self.window, event.window === window else { return incoming }
          return EventBox(event: self.handle(event, at: event.locationInWindow))
        }.event
      }
    }

    isolated deinit {
      removeMonitor()
    }

    private func removeMonitor() {
      if let monitor { NSEvent.removeMonitor(monitor) }
      monitor = nil
      route = nil
    }

    /// The event to go on to the page, or `nil` when the enclosing scroll view took it.
    func handle(_ event: NSEvent, at pointInWindow: NSPoint) -> NSEvent? {
      let routed = route(for: event, at: pointInWindow)
      let ended =
        event.momentumPhase.contains(.ended) || event.momentumPhase.contains(.cancelled)
        || event.phase.contains(.cancelled)
      if ended || (event.phase.isEmpty && event.momentumPhase.isEmpty) { route = nil }
      guard routed == .enclosing, let scrollView = outerScrollView else { return event }
      deliver(event, scrollView)
      return nil
    }

    /// The outermost scroll view around the island: an island in a row of cards has the row's sideways scroll view nearest, and that one
    /// has no vertical scrolling to give.
    private var outerScrollView: NSScrollView? {
      var found: NSScrollView?
      var view = superview
      while let current = view {
        if let scrollView = current as? NSScrollView { found = scrollView }
        view = current.superview
      }
      return found
    }

    /// Whether a click there would land on a web view: something drawn over the island keeps its own scrolling.
    private func reachesWebView(at pointInWindow: NSPoint) -> Bool {
      guard let content = window?.contentView else { return false }
      var view = content.hitTest(content.superview?.convert(pointInWindow, from: nil) ?? pointInWindow)
      while let current = view {
        if current is WKWebView { return true }
        view = current.superview
      }
      return false
    }

    private func route(for event: NSEvent, at pointInWindow: NSPoint) -> Route {
      let startsGesture = event.phase.contains(.began) || event.phase.contains(.mayBegin)
      let isGesture = !(event.phase.isEmpty && event.momentumPhase.isEmpty)
      if !startsGesture, isGesture, let route { return route }
      let over = bounds.contains(convert(pointInWindow, from: nil)) && reachesWebView(at: pointInWindow)
      let vertical = abs(event.scrollingDeltaY) >= abs(event.scrollingDeltaX)
      let decided: Route = over && vertical ? .enclosing : .page
      route = decided
      return decided
    }
  }

  @available(macOS 26, *)
  private struct WebIslandScrollPassthroughView: NSViewRepresentable {
    func makeNSView(context: Context) -> WebIslandScrollMarker { WebIslandScrollMarker() }
    func updateNSView(_ view: WebIslandScrollMarker, context: Context) {}
  }

  @available(macOS 26, *)
  extension View {
    /// The inline island hands vertical scrolling to the scroll view around it (the Mac; the iPhone's web view has its scrolling off).
    func webIslandScrollPassthrough() -> some View {
      background { WebIslandScrollPassthroughView() }
    }
  }
#else
  extension View {
    func webIslandScrollPassthrough() -> some View { self }
  }
#endif
