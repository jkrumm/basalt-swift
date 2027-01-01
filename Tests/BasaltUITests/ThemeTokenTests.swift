import SwiftUI
import Testing

@testable import BasaltCore
@testable import BasaltUI

/// The four sets of a color, by the name the export gives them.
enum ColorSet: String, CaseIterable, Sendable {
  case light, dark
  case lightContrast = "light-contrast"
  case darkContrast = "dark-contrast"

  var isDark: Bool { self == .dark || self == .darkContrast }
  var isIncreasedContrast: Bool { self == .lightContrast || self == .darkContrast }

  func color(of pair: ColorPair) -> RGBA {
    pair.resolved(isDark: isDark, isIncreasedContrast: isIncreasedContrast)
  }
}

struct ThemeTokenTests {
  /// WCAG 2.x relative luminance of an opaque sRGB color.
  private static func luminance(_ color: RGBA) -> Double {
    func linear(_ channel: Double) -> Double {
      channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * linear(color.red) + 0.7152 * linear(color.green) + 0.0722 * linear(color.blue)
  }

  static func contrast(_ first: RGBA, _ second: RGBA) -> Double {
    let (one, other) = (luminance(first), luminance(second))
    let (high, low) = (max(one, other), min(one, other))
    return (high + 0.05) / (low + 0.05)
  }

  @Test("Ink ramp reads on the panel surface (WCAG 4.5:1, 7:1 with increased contrast)", arguments: ColorSet.allCases)
  func inkContrastOnPanel(set: ColorSet) {
    let panel = set.color(of: BasaltTokens.Surface.card)
    let ramp = [
      ("ink", BasaltTokens.Ink.ink),
      ("inkMuted", BasaltTokens.Ink.inkMuted),
      ("inkFaint", BasaltTokens.Ink.inkFaint),
    ]
    for (name, pair) in ramp {
      let ratio = Self.contrast(set.color(of: pair), panel)
      #expect(ratio >= (set.isIncreasedContrast ? 7 : 4.5), "\(name) on card in \(set.rawValue) is \(ratio):1")
    }
  }

  @Test("Text on the accent fill reads (WCAG AA, 4.5:1)", arguments: ColorSet.allCases)
  func onBrandContrast(set: ColorSet) {
    let ratio = Self.contrast(
      set.color(of: BasaltTokens.Brand.onBrand), set.color(of: BasaltTokens.Brand.brandFill))
    #expect(ratio >= 4.5, "onBrand on brandFill in \(set.rawValue) is \(ratio):1")
  }

  @Test("A color pair resolves to distinct light and dark values")
  func pairResolves() {
    let pair = BasaltTokens.Surface.canvas
    #expect(pair.light != pair.dark)
    #expect(pair.light.alpha == 1)
    #expect((0...1).contains(pair.dark.red))
  }

  @Test("The four sets differ where the export differs")
  func setsDiffer() {
    let muted = BasaltTokens.Ink.inkMuted
    #expect(muted.light != muted.lightContrast)
    #expect(muted.dark != muted.darkContrast)
    // The hairline keeps its color and gains alpha.
    let hairline = BasaltTokens.Line.hairline
    #expect(hairline.light.red == hairline.lightContrast.red)
    #expect(hairline.light.alpha < hairline.lightContrast.alpha)
    #expect(hairline.dark.alpha < hairline.darkContrast.alpha)
    // The export changes no surface for increased contrast.
    #expect(BasaltTokens.Surface.canvas.light == BasaltTokens.Surface.canvas.lightContrast)
  }

  @Test("A pair of two colors keeps them with increased contrast")
  func pairOfTwo() {
    let pair = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0x1E1F22))
    #expect(pair.lightContrast == pair.light)
    #expect(pair.darkContrast == pair.dark)
  }

  @Test("Scales are monotonic")
  func scalesAreMonotonic() {
    typealias Spacing = Theme.Spacing
    let spacing = [
      Spacing.hair, Spacing.tick, Spacing.xs, Spacing.snug, Spacing.sm, Spacing.cozy, Spacing.md, Spacing.inset,
      Spacing.lg, Spacing.gutter, Spacing.xl,
    ]
    #expect(spacing == spacing.sorted())
    #expect(Theme.Radius.fine <= Theme.Radius.tight)
    #expect(Theme.Radius.tight <= Theme.Radius.card)
    let sizes = Theme.TextRole.allCases.map(\.baseSize)
    #expect(sizes == sizes.sorted())
  }
}
