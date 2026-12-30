import SwiftUI

/// How a `detailCard` pads its content.
public enum DetailCardInset: Sendable {
  /// The card insets: the default, so no caller pads a card itself.
  case card
  /// No padding: for a card of rows that pad themselves and run edge to edge (dividers, a bar along the bottom edge, a
  /// horizontally scrolling table).
  case flush
}

extension View {
  /// The flat panel a detail screen's sections sit on: panel fill, hairline border, card radius, the card insets inside,
  /// and the width the container offers. Content is clipped to it, so a full-width bar reaches the border.
  public func detailCard(_ inset: DetailCardInset = .card) -> some View {
    modifier(DetailCardModifier(inset: inset))
  }
}

private struct DetailCardModifier: ViewModifier {
  let inset: DetailCardInset
  @Environment(\.basaltDensity) private var density

  func body(content: Content) -> some View {
    let shape = RoundedRectangle(cornerRadius: Theme.Radius.card)
    content
      .padding(
        .horizontal,
        inset == .card ? density.pick(touch: Theme.Spacing.cardInsetHorizontal, desktop: Theme.Spacing.cozy) : 0
      )
      .padding(
        .vertical,
        inset == .card ? density.pick(touch: Theme.Spacing.cardInsetVertical, desktop: Theme.Spacing.snug) : 0
      )
      .frame(maxWidth: .infinity, alignment: .leading)
      .clipShape(shape)
      .background(Theme.Surface.panel, in: shape)
      .overlay { shape.strokeBorder(Theme.Surface.border, lineWidth: 0.5).allowsHitTesting(false) }
  }
}

/// A small uppercase section label with an optional trailing note ("STEPS", "TRANSCRIPT · de"). `isUppercase: false`
/// keeps the title as written.
public struct DetailSectionLabel: View {
  private let title: String
  private let trailing: String?
  private let isUppercase: Bool

  public init(_ title: String, trailing: String? = nil, isUppercase: Bool = true) {
    self.title = title
    self.trailing = trailing
    self.isUppercase = isUppercase
  }

  public var body: some View {
    HStack {
      Text(verbatim: title)
      Spacer(minLength: Theme.Spacing.sm)
      if let trailing { Text(verbatim: trailing) }
    }
    .densityFont(touch: .caption, desktop: .caption, weight: .semibold)
    .textCase(isUppercase ? .uppercase : nil)
    .foregroundStyle(Theme.Ink.muted)
    .accessibilityAddTraits(.isHeader)
  }
}
