import SwiftUI

/// One block of a ``DocumentText``: a run of text with one role.
public struct DocumentBlock: Equatable, Sendable {
  public enum Kind: Sendable, CaseIterable {
    case heading, body, caption, code
  }

  public let kind: Kind
  /// Of its attributes the bold, italic, code and strikethrough intents and the links are drawn, as parsed inline markdown
  /// has them; fonts and colours of its own are not.
  public let text: AttributedString

  public init(_ kind: Kind, _ text: AttributedString) {
    self.kind = kind
    self.text = text
  }

  /// A block drawn as it is written, without attributes.
  public init(_ kind: Kind, verbatim text: String) {
    self.init(kind, AttributedString(text))
  }
}

/// Long text to read: all blocks sit in one system text view, so a selection and a copy run across them. It is as wide as
/// it is offered and as tall as its text, for a scroll view of the caller's.
public struct DocumentText: View {
  private let blocks: [DocumentBlock]
  private let textScale: Double
  private let scrolls: Bool
  private let allows: (URL) -> Bool

  /// - Parameters:
  ///   - blocks: Drawn from top to bottom; an empty one is left out.
  ///   - textScale: Multiplies the size the density gives each block, from 0.8 to 2.
  ///   - scrolls: Gives the text a scroll view of its own, in the height it is offered.
  ///   - allows: Which links work; any other is drawn as plain text. A followed one goes to the `openURL` of the
  ///     environment. Web and mail addresses unless given; ``WebLinkPolicy/opens(_:)`` fits here.
  public init(
    _ blocks: [DocumentBlock], textScale: Double = 1, scrolls: Bool = false,
    allows: @escaping (URL) -> Bool = { ["http", "https", "mailto"].contains($0.scheme?.lowercased()) }
  ) {
    self.blocks = blocks
    self.textScale = min(max(textScale, 0.8), 2)
    self.scrolls = scrolls
    self.allows = allows
  }

  public var body: some View {
    DocumentTextRepresentable(blocks: blocks, textScale: textScale, scrolls: scrolls, allows: allows)
      // The scroll view is part of the platform view, so the other kind is a new view.
      .id(scrolls)
  }
}
