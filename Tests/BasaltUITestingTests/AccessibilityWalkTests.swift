#if os(macOS)
  import BasaltUITesting
  import SwiftUI
  import Testing

  @MainActor
  struct AccessibilityWalkTests {
    private func findings(_ view: some View) async throws -> [AccessibilityFinding] {
      let hosted = HostedView(view)
      defer { hosted.close() }
      try await hosted.settle()
      return try accessibilityFindings(in: hosted)
    }

    @Test("Named controls of a full size pass")
    func clean() async throws {
      let found = try await findings(
        VStack {
          Button("Save") {}.controlSize(.large)
          Button("Delete", systemImage: "trash") {}.labelStyle(.iconOnly).controlSize(.large)
        })
      #expect(found == [], "\(found)")
    }

    @Test("A button without a name and one that is too small are listed")
    func broken() async throws {
      let found = try await findings(
        VStack {
          Button {
          } label: {
            Color.red.frame(width: 32, height: 32)
          }.buttonStyle(.plain)
          Button {
          } label: {
            Text("Tiny").font(.system(size: 8)).frame(width: 14, height: 14)
          }.buttonStyle(.plain)
        })
      #expect(found.map(\.problem) == [.unnamed, .tooSmall], "\(found)")
    }

    @Test("The parts of a visible scroll bar are left out, and what it scrolls is still walked")
    func scrollBar() async throws {
      let hosted = HostedView(
        ScrollView([.horizontal, .vertical]) {
          VStack {
            Button {
            } label: {
              Color.red.frame(width: 32, height: 32)
            }.buttonStyle(.plain)
            Color.clear.frame(width: 800, height: 800)
          }
        })
      defer { hosted.close() }
      try await hosted.settle()
      // The system's setting decides the style, so the test sets the one that stays on screen.
      let scrollViews = scrollViews(in: try #require(hosted.window.contentView))
      for scrollView in scrollViews {
        scrollView.scrollerStyle = .legacy
        scrollView.autohidesScrollers = false
      }
      try await hosted.settle()
      #expect(scrollViews.contains { $0.verticalScroller?.isHidden == false })
      let found = try accessibilityFindings(in: hosted)
      #expect(found.map(\.problem) == [.unnamed], "\(found)")
    }

    private func scrollViews(in view: NSView) -> [NSScrollView] {
      ((view as? NSScrollView).map { [$0] } ?? []) + view.subviews.flatMap { scrollViews(in: $0) }
    }

    @Test("A view with nothing to act on is not passed as clean")
    func nothing() async {
      await #expect(throws: HelperFailure.self) { try await findings(Text("Only text")) }
    }
  }
#endif
