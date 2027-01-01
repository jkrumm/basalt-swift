#if os(macOS)
  import AppKit
  import BasaltUITesting
  import SwiftUI
  import Testing

  import BasaltCore
  @testable import BasaltDocument

  @MainActor
  struct DocumentTextTests {
    /// A document in a window that is never shown.
    @MainActor
    private struct Rig {
      let window: NSWindow
      let hosting: NSHostingView<AnyView>
      let textView: DocumentTextView

      init(_ view: some View, height: CGFloat = 600) throws {
        _ = NSApplication.shared
        hosting = NSHostingView(rootView: AnyView(view))
        window = NSWindow(
          contentRect: NSRect(x: 0, y: 0, width: 400, height: height), styleMask: [.borderless], backing: .buffered,
          defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        textView = try #require(Self.find(DocumentTextView.self, in: hosting))
      }

      func show(_ view: some View) {
        hosting.rootView = AnyView(view)
        hosting.layoutSubtreeIfNeeded()
      }

      func link(at text: String) -> URL? {
        let range = (textView.string as NSString).range(of: text)
        guard range.location != NSNotFound else { return nil }
        return textView.textStorage?.attribute(.link, at: range.location, effectiveRange: nil) as? URL
      }

      func font(of text: String) throws -> NSFont {
        let range = (textView.string as NSString).range(of: text)
        try #require(range.location != NSNotFound)
        return try #require(textView.textStorage?.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
      }

      static func find<T: NSView>(_ type: T.Type, in view: NSView) -> T? {
        if let match = view as? T { return match }
        for sub in view.subviews { if let match = find(type, in: sub) { return match } }
        return nil
      }
    }

    private static let long = String(repeating: "Some words that wrap. ", count: 30)

    private static let three: [DocumentBlock] = [
      DocumentBlock(.heading, verbatim: "Title"), DocumentBlock(.caption, verbatim: "10:24"),
      DocumentBlock(.body, verbatim: long),
    ]

    private func markdown(_ text: String) throws -> AttributedString {
      try AttributedString(
        markdown: text,
        options: AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace))
    }

    @Test("Select all over three blocks copies all three, a line each, as plain text")
    func copiesAllBlocks() throws {
      let rig = try Rig(DocumentText(Self.three))
      rig.textView.selectAll(nil)
      let board = NSPasteboard(name: NSPasteboard.Name("document-text-\(UUID().uuidString)"))
      defer { board.releaseGlobally() }
      #expect(rig.textView.writeSelection(to: board, types: rig.textView.writablePasteboardTypes))
      #expect(board.string(forType: .string) == "Title\n10:24\n\(Self.long)")
      #expect(board.data(forType: .rtf) == nil)
    }

    @Test("An empty block leaves no line")
    func emptyBlock() throws {
      let rig = try Rig(
        DocumentText([DocumentBlock(.heading, verbatim: "Title"), DocumentBlock(.body, verbatim: "")]))
      #expect(rig.textView.string == "Title")
    }

    @Test("Only allowed links are links, by default web and mail")
    func links() throws {
      let text = try markdown("[web](https://example.com) [mail](mailto:a@example.com) [file](file:///etc/hosts)")
      let rig = try Rig(DocumentText([DocumentBlock(.body, text)]))
      #expect(rig.textView.string == "web mail file")
      #expect(rig.link(at: "web") == URL(string: "https://example.com"))
      #expect(rig.link(at: "mail") != nil)
      #expect(rig.link(at: "file") == nil)

      rig.show(DocumentText([DocumentBlock(.body, text)], allows: { $0.isFileURL }))
      #expect(rig.link(at: "web") == nil)
      #expect(rig.link(at: "file") != nil)
    }

    @Test("A click on a link calls openURL once, with its address")
    func opensLink() throws {
      var opened: [URL] = []
      let view = DocumentText([DocumentBlock(.body, try markdown("[web](https://example.com)"))])
        .environment(
          \.openURL,
          OpenURLAction { url in
            opened.append(url)
            return .handled
          })
      let rig = try Rig(view)
      let link = try #require(rig.link(at: "web"))
      rig.textView.clicked(onLink: link, at: 0)
      #expect(opened == [link])
    }

    @Test("VoiceOver gets the text and its links")
    func accessibility() throws {
      let rig = try Rig(DocumentText([DocumentBlock(.body, try markdown("See [the page](https://example.com)"))]))
      #expect(rig.textView.accessibilityValue() == "See the page")
      let text = try #require(rig.textView.accessibilityAttributedString(for: NSRange(location: 0, length: 12)))
      #expect(text.attribute(.accessibilityLink, at: 5, effectiveRange: nil) != nil)
      #expect(text.attribute(.accessibilityLink, at: 0, effectiveRange: nil) == nil)
    }

    @Test("The height grows when the width shrinks, with the scale and with the density")
    func height() throws {
      func height(width: CGFloat, scale: Double = 1, density: BasaltDensity = .desktop) -> CGFloat {
        let view = DocumentText(Self.three, textScale: scale).environment(\.basaltDensity, density).frame(width: width)
        return NSHostingView(rootView: view.fixedSize(horizontal: false, vertical: true)).fittingSize.height
      }
      let normal = height(width: 400)
      #expect(normal > 40)
      #expect(height(width: 200) > normal * 1.5)
      #expect(height(width: 400, scale: 1.5) > normal * 1.5)
      #expect(height(width: 400, scale: 0.8) < normal)
      #expect(height(width: 400, scale: 5) == height(width: 400, scale: 2))
      #expect(height(width: 400, density: .touch) > normal)
    }

    @Test("In a scroll view it is as tall as its text, also after the scale changed")
    func fitsText() throws {
      func view(scale: Double) -> some View { ScrollView { DocumentText(Self.three, textScale: scale) } }
      let rig = try Rig(view(scale: 1))
      let first = rig.textView.frame.height
      let layout = try #require(rig.textView.layoutManager)
      let container = try #require(rig.textView.textContainer)
      layout.ensureLayout(for: container)
      #expect(abs(layout.usedRect(for: container).height - first) <= 1)
      #expect(rig.textView.frame.width == 400)
      rig.show(view(scale: 2))
      #expect(rig.textView.frame.height > first * 2)
    }

    @Test("Equal content and a new scale keep the selection, another text drops it")
    func selection() throws {
      let rig = try Rig(DocumentText(Self.three))
      let range = NSRange(location: 2, length: 12)
      rig.textView.setSelectedRange(range)
      rig.show(DocumentText(Self.three))
      #expect(rig.textView.selectedRange() == range)
      rig.show(DocumentText(Self.three, textScale: 1.5))
      #expect(try rig.font(of: "Some").pointSize == NSFont.preferredFont(forTextStyle: .body).pointSize * 1.5)
      #expect(rig.textView.selectedRange() == range)
      rig.show(DocumentText([DocumentBlock(.body, verbatim: Self.long)]))
      #expect(rig.textView.selectedRange().length == 0)
    }

    @Test("Markdown's intents become fonts and a line through")
    func intents() throws {
      let text = try markdown("plain **bold** *slanted* ***both*** `code` ~~gone~~")
      let rig = try Rig(DocumentText([DocumentBlock(.body, text)]))
      func traits(_ word: String) throws -> NSFontDescriptor.SymbolicTraits {
        try rig.font(of: word).fontDescriptor.symbolicTraits
      }
      #expect(try traits("plain").isDisjoint(with: [.bold, .italic, .monoSpace]))
      #expect(try traits("bold").contains(.bold))
      #expect(try traits("slanted").contains(.italic))
      #expect(try traits("both").isSuperset(of: [.bold, .italic]))
      #expect(try traits("code").contains(.monoSpace))
      let gone = (rig.textView.string as NSString).range(of: "gone").location
      #expect(rig.textView.textStorage?.attribute(.strikethroughStyle, at: gone, effectiveRange: nil) as? Int == 1)
    }

    @Test("Cmd-F opens the find bar of a document that scrolls itself")
    func findBar() throws {
      let rig = try Rig(DocumentText(Self.three, scrolls: true), height: 100)
      let scrollView = try #require(rig.textView.enclosingScrollView)
      #expect(scrollView.frame.height == 100)
      #expect(rig.textView.frame.height > 100)
      let event = try #require(
        NSEvent.keyEvent(
          with: .keyDown, location: .zero, modifierFlags: .command, timestamp: 0, windowNumber: rig.window.windowNumber,
          context: nil, characters: "f", charactersIgnoringModifiers: "f", isARepeat: false, keyCode: 3))
      #expect(!rig.window.performKeyEquivalent(with: event), "without the focus it is the app's")
      #expect(rig.window.makeFirstResponder(rig.textView))
      #expect(rig.window.performKeyEquivalent(with: event))
      #expect(scrollView.isFindBarVisible)
    }

    @Test("Light and dark colours differ, in the text and in the picture")
    func appearances() async throws {
      let text = try markdown(
        "Body with **bold**, *slanted*, `code`, ~~gone~~, a [link](https://example.com) and more words.")
      let view = DocumentText([
        DocumentBlock(.heading, verbatim: "A heading"), DocumentBlock(.caption, verbatim: "10:24"),
        DocumentBlock(.body, text), DocumentBlock(.code, verbatim: "let answer = 42\nprint(answer)"),
        DocumentBlock(.body, verbatim: Self.long),
      ])
      let rig = try Rig(view)
      let color = try #require(
        rig.textView.textStorage?.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor)
      func red(_ name: NSAppearance.Name) throws -> CGFloat {
        var drawn: NSColor?
        try #require(NSAppearance(named: name)).performAsCurrentDrawingAppearance {
          drawn = color.usingColorSpace(.sRGB)
        }
        return try #require(drawn).redComponent
      }
      #expect(try red(.aqua) < 0.3)
      #expect(try red(.darkAqua) > 0.7)

      // Kept in `.build/snapshots` to be looked at.
      let directory = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../.build/snapshots", directoryHint: .isDirectory).standardizedFileURL
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      var pictures: [Data] = []
      for appearance in SnapshotAppearance.allCases {
        let renderer = SnapshotRenderer(view.padding(), width: 400, appearance: appearance, title: "Document")
        defer { renderer.close() }
        await renderer.settle()
        let picture = try renderer.png()
        try picture.write(to: directory.appending(path: "document-\(appearance.rawValue).png"))
        pictures.append(picture)
      }
      #expect(pictures[0] != pictures[1])
    }
  }
#endif
