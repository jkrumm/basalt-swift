import SwiftUI

#if canImport(UIKit)
  import UIKit

  typealias PlatformFont = UIFont
  typealias PlatformColor = UIColor
#elseif canImport(AppKit)
  import AppKit

  typealias PlatformFont = NSFont
  typealias PlatformColor = NSColor
#endif

/// Turns blocks into the one attributed string a text view holds.
@MainActor
struct DocumentTypesetter {
  /// Kept, so that two strings with equal content are equal.
  private static let ink = PlatformColor(Theme.Ink.primary)
  private static let muted = PlatformColor(Theme.Ink.muted)
  static let linkColor = PlatformColor(Theme.Accent.tint)

  let density: BasaltDensity
  let textScale: Double
  /// Has an effect on iOS only: a Mac has no Dynamic Type.
  let dynamicTypeSize: DynamicTypeSize
  let allows: (URL) -> Bool

  func attributedString(for blocks: [DocumentBlock]) -> NSAttributedString {
    let shown = blocks.filter { !$0.text.characters.isEmpty }
    let result = NSMutableAttributedString()
    for (index, block) in shown.enumerated() {
      let start = result.length
      for run in block.text.runs {
        let text = String(block.text[run.range].characters)
        result.append(NSAttributedString(string: text, attributes: attributes(of: run, in: block.kind)))
      }
      let isLast = index == shown.count - 1
      if !isLast {
        let font = font(for: block.kind, intent: [])
        result.append(NSAttributedString(string: "\n", attributes: [.font: font]))
      }
      let range = NSRange(location: start, length: result.length - start)
      result.addAttribute(.paragraphStyle, value: paragraphStyle(gap: 0), range: range)
      if !isLast {
        // Only the block's last line has the gap below it: a line break inside a block is no new block.
        let lastLine = (result.string as NSString).paragraphRange(for: NSRange(location: result.length - 1, length: 0))
        result.addAttribute(
          .paragraphStyle, value: paragraphStyle(gap: gap(below: block.kind)),
          range: NSIntersectionRange(lastLine, range))
      }
    }
    return result
  }

  private func attributes(
    of run: AttributedString.Runs.Run, in kind: DocumentBlock.Kind
  ) -> [NSAttributedString.Key: Any] {
    let intent = run.inlinePresentationIntent ?? []
    var attributes: [NSAttributedString.Key: Any] = [
      .font: font(for: kind, intent: intent),
      .foregroundColor: kind == .caption ? Self.muted : Self.ink,
    ]
    if intent.contains(.strikethrough) {
      attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
    }
    if let url = run.link, allows(url) { attributes[.link] = url }
    return attributes
  }

  private func paragraphStyle(gap: CGFloat) -> NSParagraphStyle {
    let style = NSMutableParagraphStyle()
    style.lineSpacing = density.pick(touch: Theme.Spacing.snug, desktop: Theme.Spacing.hair)
    style.paragraphSpacing = gap
    return style
  }

  /// A heading and a caption belong to the block below them.
  private func gap(below kind: DocumentBlock.Kind) -> CGFloat {
    switch kind {
    case .heading, .caption: Theme.Spacing.snug
    case .body, .code: Theme.Spacing.sectionTop
    }
  }

  // MARK: Fonts

  private func font(for kind: DocumentBlock.Kind, intent: InlinePresentationIntent) -> PlatformFont {
    let size = size(of: kind) * textScale
    let weight: PlatformFont.Weight =
      if intent.contains(.stronglyEmphasized) { .bold } else if kind == .heading { .semibold } else { .regular }
    let isCode = kind == .code || intent.contains(.code)
    let font =
      isCode
      ? PlatformFont.monospacedSystemFont(ofSize: size, weight: weight)
      : PlatformFont.systemFont(ofSize: size, weight: weight)
    return intent.contains(.emphasized) ? font.italic : font
  }

  private func size(of kind: DocumentBlock.Kind) -> CGFloat {
    switch density {
    case .touch: touchRole(of: kind).size(at: dynamicTypeSize)
    case .desktop: desktopRole(of: kind).size(at: dynamicTypeSize)
    }
  }

  private func touchRole(of kind: DocumentBlock.Kind) -> Theme.TextRole {
    switch kind {
    case .heading: .title3
    case .body: .body
    case .caption: .footnote
    case .code: .callout
    }
  }

  private func desktopRole(of kind: DocumentBlock.Kind) -> Theme.MacTextRole {
    switch kind {
    case .heading: .lead
    case .body, .code: .body
    case .caption: .caption
    }
  }
}

// MARK: Sizes for a platform font

extension Theme.TextRole {
  /// The size `themeFont` draws this role at.
  fileprivate func size(at dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    #if canImport(UIKit)
      UIFontMetrics(forTextStyle: UIFont.TextStyle(textStyle)).scaledValue(
        for: baseSize, compatibleWith: UITraitCollection(dynamicTypeSize))
    #else
      baseSize
    #endif
  }
}

extension Theme.MacTextRole {
  /// The size `macFont` draws this role at.
  fileprivate func size(at dynamicTypeSize: DynamicTypeSize) -> CGFloat {
    let style = PlatformFont.TextStyle(textStyle)
    #if canImport(UIKit)
      return UIFont.preferredFont(forTextStyle: style, compatibleWith: UITraitCollection(dynamicTypeSize)).pointSize
    #else
      return NSFont.preferredFont(forTextStyle: style).pointSize
    #endif
  }
}

#if canImport(UIKit)
  extension UITraitCollection {
    fileprivate convenience init(_ dynamicTypeSize: DynamicTypeSize) {
      self.init(preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
    }
  }
#endif

extension PlatformFont.TextStyle {
  // swiftlint:disable:next cyclomatic_complexity - one case per text style of the system, no branching logic
  fileprivate init(_ style: Font.TextStyle) {
    self =
      switch style {
      case .largeTitle: .largeTitle
      case .title: .title1
      case .title2: .title2
      case .title3: .title3
      case .headline: .headline
      case .subheadline: .subheadline
      case .callout: .callout
      case .footnote: .footnote
      case .caption: .caption1
      case .caption2: .caption2
      default: .body
      }
  }
}

extension PlatformFont {
  /// The same font slanted, its weight and width kept.
  fileprivate var italic: PlatformFont {
    #if canImport(UIKit)
      let traits = fontDescriptor.symbolicTraits.union(.traitItalic)
      return fontDescriptor.withSymbolicTraits(traits).map { UIFont(descriptor: $0, size: pointSize) } ?? self
    #else
      let traits = fontDescriptor.symbolicTraits.union(.italic)
      return NSFont(descriptor: fontDescriptor.withSymbolicTraits(traits), size: pointSize) ?? self
    #endif
  }
}
