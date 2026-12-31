#if os(macOS)
  import BasaltUITesting
  import Observation
  import SwiftUI
  import Testing

  @MainActor
  @Observable
  private final class Panel {
    var isOpen = false
  }

  /// Two fields and a panel over them that takes the focus; only the one that `restores` gives it back.
  private struct Screen: View {
    let panel: Panel
    let restores: Bool
    private enum Field { case title, note, search }
    @FocusState private var focus: Field?

    var body: some View {
      VStack {
        TextField("Title", text: .constant("")).focused($focus, equals: .title)
        TextField("Note", text: .constant("")).focused($focus, equals: .note)
      }
      .overlay {
        if panel.isOpen {
          TextField("Search", text: .constant("")).focused($focus, equals: .search).onAppear { focus = .search }
        }
      }
      .onAppear { focus = .note }
      .onChange(of: panel.isOpen) {
        if !panel.isOpen { focus = restores ? .note : nil }
      }
    }
  }

  @MainActor
  @Suite(.serialized)
  struct FocusReturnsTests {
    private func check(restores: Bool) async throws {
      let panel = Panel()
      let hosted = HostedView(Screen(panel: panel, restores: restores))
      defer { hosted.close() }
      try await focusReturns(in: hosted, open: { panel.isOpen = true }, close: { panel.isOpen = false })
    }

    @Test("A panel that gives the focus back passes")
    func restored() async throws {
      try await check(restores: true)
    }

    @Test("A panel that loses the focus is caught")
    func lost() async {
      let error = await #expect(throws: HelperFailure.self) { try await check(restores: false) }
      #expect(error?.description.hasPrefix("focus was on") == true)
    }
  }
#endif
