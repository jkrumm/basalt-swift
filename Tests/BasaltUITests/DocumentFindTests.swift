#if os(macOS)
  import AppKit
  import BasaltUITesting
  import SwiftUI
  import Testing

  import BasaltCore
  @testable import BasaltDocument

  /// The find of a document, in live windows far off screen.
  @MainActor
  struct DocumentFindTests {
    private static let blocks = [
      DocumentBlock(.body, verbatim: String(repeating: "Some words that wrap. ", count: 200))
    ]

    private func textView(in hosted: HostedView) throws -> DocumentTextView {
      func search(_ view: NSView) -> DocumentTextView? {
        view as? DocumentTextView ?? view.subviews.lazy.compactMap(search).first
      }
      return try #require(hosted.window.contentView.flatMap(search))
    }

    private func key(_ characters: String, code: UInt16, _ flags: NSEvent.ModifierFlags, in window: NSWindow) throws
      -> NSEvent
    {
      try #require(
        NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: window.windowNumber,
          context: nil, characters: characters, charactersIgnoringModifiers: characters, isARepeat: false, keyCode: code
        ))
    }

    @Test("Opened from outside, the find bar is in the caller's scroll view and Escape returns to the text")
    func findFromOutside() async throws {
      let find = DocumentFind()
      let hosted = HostedView(ScrollView { DocumentText(Self.blocks, find: find) })
      defer { hosted.close() }
      try await hosted.settle()
      let textView = try textView(in: hosted)
      let scrollView = try #require(textView.enclosingScrollView)
      #expect(scrollView.documentView !== textView, "the scroll view is the caller's")

      for _ in 1...2 {
        find.open()
        #expect(scrollView.isFindBarVisible)
        let bar = try #require(scrollView.findBarView)
        let field = try #require(hosted.window.firstResponder as? NSTextView)
        #expect(field.isDescendant(of: bar), "the keyboard is in the search field")
        field.keyDown(with: try key("\u{1b}", code: 53, [], in: hosted.window))
        #expect(!scrollView.isFindBarVisible)
        #expect(hosted.window.firstResponder === textView)
      }
    }

    @Test(
      "Cmd-F opens the find bar in the caller's scroll view, or is the app's when asked to", arguments: [true, false])
    func commandF(takesCommandF: Bool) async throws {
      let hosted = HostedView(ScrollView { DocumentText(Self.blocks, takesCommandF: takesCommandF) })
      defer { hosted.close() }
      try await hosted.settle()
      let textView = try textView(in: hosted)
      #expect(hosted.window.makeFirstResponder(textView))
      // A key the window leaves unhandled goes on to the app's menu.
      let taken = hosted.window.performKeyEquivalent(with: try key("f", code: 3, .command, in: hosted.window))
      #expect(taken == takesCommandF)
      #expect(textView.enclosingScrollView?.isFindBarVisible == takesCommandF)
    }

    @Test("A text that goes takes its find bar out of the caller's scroll view")
    func removed() async throws {
      let find = DocumentFind()
      let hosted = HostedView(ScrollView { DocumentText(Self.blocks, find: find) })
      defer { hosted.close() }
      try await hosted.settle()
      let textView = try textView(in: hosted)
      let scrollView = try #require(textView.enclosingScrollView)
      find.open()
      #expect(scrollView.isFindBarVisible)
      textView.removeFromSuperview()
      #expect(!scrollView.isFindBarVisible)
    }

    @Test("A named document has a name in the accessibility tree", arguments: [false, true])
    func named(scrolls: Bool) async throws {
      func unnamed(_ label: String?) async throws -> [String] {
        let view =
          scrolls
          ? AnyView(DocumentText(Self.blocks, scrolls: true, label: label))
          : AnyView(ScrollView { DocumentText(Self.blocks, label: label) })
        let hosted = HostedView(view)
        defer { hosted.close() }
        try await hosted.settle()
        return try accessibilityFindings(in: hosted).filter { $0.problem == .unnamed }.map(\.role)
          // A scroll bar's own parts are the system's, and show where the Mac always draws them.
          .filter { $0 == NSAccessibility.Role.textArea.rawValue }
      }
      #expect(try await unnamed(nil) == [NSAccessibility.Role.textArea.rawValue], "the walk reaches the text")
      #expect(try await unnamed("Message") == [])
    }
  }
#endif
