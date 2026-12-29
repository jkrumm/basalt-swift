import SwiftUI

extension Theme {
  /// The basalt type scale. Each role keeps its basalt point size at the default Dynamic Type
  /// setting and scales with the user's preference relative to a matching system text style.
  public enum TextRole: CaseIterable, Sendable {
    case nano, micro, caption, footnote, subheadline, callout, body, title3, kpi, title, display

    public var baseSize: CGFloat {
      switch self {
      case .nano, .micro: CGFloat(BasaltTokens.TextSize.micro)
      case .caption: CGFloat(BasaltTokens.TextSize.xs)
      case .footnote: CGFloat(BasaltTokens.TextSize.sm)
      case .subheadline: CGFloat(BasaltTokens.TextSize.md)
      case .callout: CGFloat(BasaltTokens.TextSize.base)
      case .body: CGFloat(BasaltTokens.TextSize.lg)
      case .title3, .kpi: CGFloat(BasaltTokens.TextSize.stat)
      case .title: CGFloat(BasaltTokens.TextSize.answer)
      case .display: CGFloat(BasaltTokens.TextSize.display)
      }
    }

    public var textStyle: Font.TextStyle {
      switch self {
      case .nano, .micro: .caption2
      case .caption: .caption
      case .footnote: .footnote
      case .subheadline: .subheadline
      case .callout: .callout
      case .body: .body
      case .title3: .title3
      case .kpi: .title2
      case .title: .title
      case .display: .largeTitle
      }
    }
  }

  /// The type scale of a Mac app, in the sizes of Apple's macOS guidelines. macOS has no Dynamic Type, so these are fixed
  /// point sizes; the roles of ``TextRole`` are the iPhone's and read oversized on a Mac.
  public enum MacTextRole: CaseIterable, Sendable {
    /// 11 pt: metadata lines, section labels, badges, timestamps.
    case caption
    /// 13 pt: list rows, body text, form labels, buttons.
    case body
    /// 15 pt: a lead text, an empty state's title.
    case lead
    /// 18 pt: the detail's headline.
    case title

    public var size: CGFloat {
      switch self {
      case .caption: 11
      case .body: 13
      case .lead: 15
      case .title: 18
      }
    }
  }
}

private struct ThemeFontModifier: ViewModifier {
  let weight: Font.Weight
  @ScaledMetric private var size: CGFloat

  init(role: Theme.TextRole, weight: Font.Weight) {
    self.weight = weight
    _size = ScaledMetric(wrappedValue: role.baseSize, relativeTo: role.textStyle)
  }

  func body(content: Content) -> some View {
    content.font(.system(size: size, weight: weight))
  }
}

extension View {
  /// Applies a basalt type-scale role, scaled by Dynamic Type.
  public func themeFont(_ role: Theme.TextRole, weight: Font.Weight = .regular) -> some View {
    modifier(ThemeFontModifier(role: role, weight: weight))
  }

  /// Applies a macOS text role (fixed size, the system font).
  public func macFont(_ role: Theme.MacTextRole, weight: Font.Weight = .regular) -> some View {
    font(.system(size: role.size, weight: weight))
  }
}
