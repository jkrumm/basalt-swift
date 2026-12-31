#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import BasaltUI

  /// A scroll view with a real island in the middle: scroll events over the island move the scroll view.
  @MainActor
  @Suite(.serialized)
  struct WebIslandScrollTests {
    @available(macOS 26, *)
    @MainActor
    private struct Rig {
      let window: NSWindow
      let marker: WebIslandScrollMarker

      /// A point inside the island, in window coordinates.
      var overIsland: NSPoint { marker.convert(NSPoint(x: marker.bounds.midX, y: marker.bounds.midY), to: nil) }
    }

    private static func find<T: NSView>(_ type: T.Type, in view: NSView) -> T? {
      if let match = view as? T { return match }
      for sub in view.subviews { if let match = find(type, in: sub) { return match } }
      return nil
    }

    /// A 400 x 300 window holding a scroll view much taller than it: space, an inline island, space.
    @available(macOS 26, *)
    private func makeRig(covered: Bool) async throws -> Rig {
      _ = NSApplication.shared
      let island = WebIsland(
        page: "page.html", configuration: WebIslandConfiguration(bundle: .module, folder: "WebIsland"))
      let hosting = NSHostingView(
        rootView: ScrollView {
          VStack(spacing: 0) {
            Color.clear.frame(height: 900)
            WebIslandView(island)
              .overlay { if covered { Button("Over the island") {}.frame(maxWidth: .infinity, maxHeight: .infinity) } }
            Color.clear.frame(height: 900)
          }
        })
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.borderless], backing: .buffered,
        defer: false)
      window.contentView = hosting
      let deadline = ContinuousClock.now + .seconds(120)
      while ContinuousClock.now < deadline {
        hosting.layoutSubtreeIfNeeded()
        if island.isReady, let scrollView = Self.find(NSScrollView.self, in: hosting),
          let marker = Self.find(WebIslandScrollMarker.self, in: hosting)
        {
          // The island starts 900 pt down: bring it into the window's middle.
          scrollView.contentView.scroll(to: NSPoint(x: 0, y: 800))
          scrollView.reflectScrolledClipView(scrollView.contentView)
          hosting.layoutSubtreeIfNeeded()
          return Rig(window: window, marker: marker)
        }
        try await Task.sleep(for: .milliseconds(50))
      }
      return try #require(nil as Rig?, "the island never appeared")
    }

    private func wheel(dx: Int32 = 0, dy: Int32) throws -> NSEvent {
      let event = try #require(
        CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: dy, wheel2: dx, wheel3: 0))
      return try #require(NSEvent(cgEvent: event))
    }

    @Test("A vertical wheel over the island goes to the scroll view, a horizontal one to the page")
    func routes() async throws {
      guard #available(macOS 26, *) else { return }
      let rig = try await makeRig(covered: false)
      var delivered = 0
      rig.marker.deliver = { _, _ in delivered += 1 }
      #expect(rig.marker.handle(try wheel(dy: -40), at: rig.overIsland) == nil)
      #expect(rig.marker.handle(try wheel(dx: -40, dy: 3), at: rig.overIsland) != nil)
      #expect(rig.marker.handle(try wheel(dy: -40), at: NSPoint(x: 4, y: 4)) != nil)
      #expect(delivered == 1)
    }

    @Test("A view drawn over the island keeps its own scrolling")
    func covered() async throws {
      guard #available(macOS 26, *) else { return }
      let rig = try await makeRig(covered: true)
      #expect(rig.marker.handle(try wheel(dy: -40), at: rig.overIsland) != nil)
    }
  }
#endif
