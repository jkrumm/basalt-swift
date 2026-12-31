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

    @Test("A view with nothing to act on is not passed as clean")
    func nothing() async {
      await #expect(throws: HelperFailure.self) { try await findings(Text("Only text")) }
    }
  }
#endif
