import BasaltUI
import SwiftUI

extension View {
  // __IF_MAC__
  /// What every window and the popover have in common. The scenes and the pictures both put it at the root.
  public func appRoot() -> some View {
    environment(\.basaltDensity, .desktop).tint(Theme.Accent.tint)
  }
  // __IF_IOS__
  /// What every screen has in common. The scene and the pictures both put it at the root.
  public func appRoot() -> some View {
    environment(\.basaltDensity, .touch).tint(Theme.Accent.tint)
  }
  // __END__
}
