import SwiftUI

/// How tightly a component is set: for a pointer or for a finger.
public enum BasaltDensity: Sendable {
  case desktop, touch

  static var platformDefault: BasaltDensity {
    #if os(macOS)
      .desktop
    #else
      .touch
    #endif
  }

  /// The system text style of a component's running text.
  var textStyle: Font.TextStyle {
    switch self {
    case .desktop: .callout
    case .touch: .footnote
    }
  }
}

extension EnvironmentValues {
  /// The density components are drawn at; the platform's unless a view sets another.
  @Entry public var basaltDensity: BasaltDensity = .platformDefault
}
