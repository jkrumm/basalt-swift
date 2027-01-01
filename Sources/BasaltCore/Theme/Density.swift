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

  /// The one of two values this density takes.
  package func pick<Value>(touch: Value, desktop: Value) -> Value {
    switch self {
    case .desktop: desktop
    case .touch: touch
    }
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

extension View {
  /// The basalt role on touch, the system's Mac role on a desktop.
  package func densityFont(touch: Theme.TextRole, desktop: Theme.MacTextRole, weight: Font.Weight = .regular)
    -> some View
  {
    modifier(DensityFontModifier(touch: touch, desktop: desktop, weight: weight))
  }
}

private struct DensityFontModifier: ViewModifier {
  let touch: Theme.TextRole
  let desktop: Theme.MacTextRole
  let weight: Font.Weight
  @Environment(\.basaltDensity) private var density

  func body(content: Content) -> some View {
    switch density {
    case .touch: content.themeFont(touch, weight: weight)
    case .desktop: content.macFont(desktop, weight: weight)
    }
  }
}
