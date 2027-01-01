import SwiftUI

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

extension Theme {
  public enum Motion {
    /// A selection moving to its new place.
    public static let selection = Animation.spring(response: 0.35, dampingFraction: 0.85)

    /// The animation to run, or none when the person asked for reduced motion.
    public static func resolved(_ animation: Animation?, reduceMotion: Bool) -> Animation? {
      reduceMotion ? nil : animation
    }

    /// The system's setting, for code with no environment to read it from. A test replaces it.
    @MainActor static var systemReducesMotion: @MainActor () -> Bool = {
      #if os(macOS)
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
      #else
        UIAccessibility.isReduceMotionEnabled
      #endif
    }
  }
}

private struct BasaltAnimationModifier<Value: Equatable>: ViewModifier {
  let animation: Animation?
  let value: Value
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    // swiftlint:disable:next raw_animation - this is what basaltAnimation is made of
    content.animation(Theme.Motion.resolved(animation, reduceMotion: reduceMotion), value: value)
  }
}

extension View {
  /// SwiftUI's `animation(_:value:)`, standing still under Reduce Motion. Pass nil while the scene has to stand still,
  /// such as when it is off screen.
  public func basaltAnimation(_ animation: Animation?, value: some Equatable) -> some View {
    modifier(BasaltAnimationModifier(animation: animation, value: value))
  }
}

/// SwiftUI's `withAnimation`, standing still under Reduce Motion, for a change made by an action. Pass nil while the
/// scene has to stand still, such as when it is off screen.
@MainActor
public func withBasaltAnimation<Result>(
  _ animation: Animation? = .default, _ body: () throws -> Result
) rethrows -> Result {
  let reduceMotion = Theme.Motion.systemReducesMotion()
  // swiftlint:disable:next raw_animation - this is what withBasaltAnimation is made of
  return try withAnimation(Theme.Motion.resolved(animation, reduceMotion: reduceMotion), body)
}
