#if os(macOS)
  import AppKit
  import SwiftUI

  /// A view in a real window far off screen, which takes no focus from the user: for the checks that need a live view,
  /// with its focus, its animations and its accessibility tree.
  @MainActor
  public struct HostedView {
    public let window: NSWindow

    public init(_ content: some View, width: CGFloat = 400, height: CGFloat = 300) {
      let size = NSSize(width: width, height: height)
      requestAccessibilityTree()
      window = OffscreenWindow(
        contentRect: NSRect(origin: NSPoint(x: -30000, y: -30000), size: size), styleMask: [.titled],
        backing: .buffered, defer: false)
      window.isReleasedWhenClosed = false
      window.contentViewController = NSHostingController(rootView: content)
      window.setContentSize(size)
      window.orderFrontRegardless()
      // Tells the views they are in the key window, which only the window server could make real.
      window.becomeKey()
      window.becomeMain()
    }

    /// Gives SwiftUI time to lay out, to update and to finish short animations.
    public func settle(for duration: Duration = .milliseconds(300)) async throws {
      try await Task.sleep(for: duration)
      window.contentView?.layoutSubtreeIfNeeded()
    }

    public func close() {
      window.contentViewController = nil
      window.close()
    }
  }
#endif
