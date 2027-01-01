import BasaltUI
import SwiftUI

extension View {
  /// What every window and the popover have in common. The scenes and the pictures both put it at the root.
  public func appRoot() -> some View {
    environment(\.basaltDensity, .desktop).tint(Theme.Accent.tint)
  }
}
