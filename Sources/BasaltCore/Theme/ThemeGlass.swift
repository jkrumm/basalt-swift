import SwiftUI

/// The one place that asks which system draws the glass. macOS 26 and iOS 26 have it; macOS 15 gets a flat panel with a
/// hairline in the same shape, so a view is written once.
extension View {
  /// Puts the view on glass in `shape`.
  ///
  /// - Parameters:
  ///   - tint: Colors the glass, for a filled or a warning control.
  ///   - isInteractive: Lets the glass react to touch and pointer; for a control, not for a banner.
  @ViewBuilder
  public func themeGlass(
    in shape: some InsettableShape = .capsule, tint: Color? = nil, isInteractive: Bool = false
  ) -> some View {
    if #available(macOS 26, *) {
      glassEffect(.regular.tint(tint).interactive(isInteractive), in: shape)
    } else {
      modifier(PanelGlass(shape: shape, tint: tint))
    }
  }

  /// Draws the buttons inside the view as glass buttons.
  @ViewBuilder
  public func themeGlassButton() -> some View {
    if #available(macOS 26, *) {
      buttonStyle(.glass)
    } else {
      buttonStyle(PanelGlassButtonStyle())
    }
  }
}

/// The stand-in for glass where the system has none.
struct PanelGlass<S: InsettableShape>: ViewModifier {
  let shape: S
  var tint: Color?

  func body(content: Content) -> some View {
    content
      .background(tint ?? .clear, in: shape)
      .background(Theme.Surface.panel, in: shape)
      .overlay { shape.strokeBorder(Theme.Surface.hairline).allowsHitTesting(false) }
  }
}

struct PanelGlassButtonStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .padding(.horizontal, Theme.Spacing.md)
      .padding(.vertical, Theme.Spacing.snug)
      .modifier(PanelGlass(shape: .capsule))
      .contentShape(.capsule)
      .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
  }
}
