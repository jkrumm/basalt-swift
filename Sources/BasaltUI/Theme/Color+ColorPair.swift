import SwiftUI

#if canImport(UIKit)
  import UIKit
#elseif canImport(AppKit)
  import AppKit
#endif

extension Color {
  /// A color that follows the appearance it is drawn in: light or dark, with or without increased contrast.
  public init(_ pair: ColorPair) {
    #if canImport(UIKit)
      self.init(
        uiColor: UIColor { traits in
          let rgba = pair.resolved(
            isDark: traits.userInterfaceStyle == .dark, isIncreasedContrast: traits.accessibilityContrast == .high)
          return UIColor(red: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
        })
    #elseif canImport(AppKit)
      self.init(
        nsColor: NSColor(name: nil) { appearance in
          let rgba = pair.resolved(for: appearance.bestMatch(from: ColorPair.appearanceNames))
          return NSColor(srgbRed: rgba.red, green: rgba.green, blue: rgba.blue, alpha: rgba.alpha)
        })
    #endif
  }
}

#if canImport(AppKit) && !canImport(UIKit)
  extension ColorPair {
    static let appearanceNames: [NSAppearance.Name] = [
      .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
    ]

    /// The value for one of ``appearanceNames``; light for an appearance that matches none.
    func resolved(for name: NSAppearance.Name?) -> RGBA {
      switch name {
      case .darkAqua: dark
      case .accessibilityHighContrastAqua: lightContrast
      case .accessibilityHighContrastDarkAqua: darkContrast
      default: light
      }
    }
  }
#endif
