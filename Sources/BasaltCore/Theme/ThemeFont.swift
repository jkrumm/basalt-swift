import SwiftUI

#if canImport(UIKit)
  import UIKit

  package typealias PlatformTextStyle = UIFont.TextStyle
#elseif canImport(AppKit)
  import AppKit

  package typealias PlatformTextStyle = NSFont.TextStyle
#endif

extension EnvironmentValues {
  /// What `macFont` and `themeFont` multiply their point size by on a Mac, which has no system text size for apps. An app
  /// that offers its own sizes sets it at each root view; 1 draws the system's. It changes nothing on the iPhone.
  @Entry public var macTextScale: CGFloat = 1
}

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

  /// The type scale of a Mac app: each role is one of Apple's system text styles, at the size macOS gives it. The roles
  /// of ``TextRole`` are the iPhone's and read oversized on a Mac.
  public enum MacTextRole: CaseIterable, Sendable {
    /// Metadata lines, section labels, badges, timestamps.
    case caption
    /// List rows, body text, form labels, buttons.
    case body
    /// A lead text, an empty state's title.
    case lead
    /// The detail's headline.
    case title

    public var textStyle: Font.TextStyle {
      switch self {
      case .caption: .subheadline
      case .body: .body
      case .lead: .title3
      case .title: .title2
      }
    }

    #if os(macOS)
      /// The point size macOS gives the role's text style.
      package var pointSize: CGFloat {
        NSFont.preferredFont(forTextStyle: PlatformTextStyle(textStyle)).pointSize
      }
    #endif
  }
}

extension PlatformTextStyle {
  // swiftlint:disable:next cyclomatic_complexity - one case per text style of the system, no branching logic
  package init(_ style: Font.TextStyle) {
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

private struct ThemeFontModifier: ViewModifier {
  let weight: Font.Weight
  @ScaledMetric private var size: CGFloat
  @Environment(\.macTextScale) private var macTextScale

  init(role: Theme.TextRole, weight: Font.Weight) {
    self.weight = weight
    _size = ScaledMetric(wrappedValue: role.baseSize, relativeTo: role.textStyle)
  }

  func body(content: Content) -> some View {
    #if os(macOS)
      content.font(.system(size: size * macTextScale, weight: weight))
    #else
      content.font(.system(size: size, weight: weight))
    #endif
  }
}

private struct MacFontModifier: ViewModifier {
  let role: Theme.MacTextRole
  let weight: Font.Weight
  @Environment(\.macTextScale) private var scale

  // One view type at every scale, so a field keeps its focus when the size changes.
  func body(content: Content) -> some View {
    content.font(font)
  }

  /// At 1 it is the system's text style itself.
  private var font: Font {
    #if os(macOS)
      if scale != 1 { return .system(size: role.pointSize * scale, weight: weight) }
    #endif
    return .system(role.textStyle, weight: weight)
  }
}

extension View {
  /// Applies a basalt type-scale role, scaled by Dynamic Type, and by `macTextScale` on a Mac.
  public func themeFont(_ role: Theme.TextRole, weight: Font.Weight = .regular) -> some View {
    modifier(ThemeFontModifier(role: role, weight: weight))
  }

  /// Applies a macOS text role (a system text style, the system font), scaled by `macTextScale`.
  public func macFont(_ role: Theme.MacTextRole, weight: Font.Weight = .regular) -> some View {
    modifier(MacFontModifier(role: role, weight: weight))
  }
}
