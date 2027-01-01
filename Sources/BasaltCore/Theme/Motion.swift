import SwiftUI

extension Theme {
  public enum Motion {
    /// A selection moving to its new place.
    public static let selection = Animation.spring(response: 0.35, dampingFraction: 0.85)

    /// The animation to run, or none when the person asked for reduced motion.
    public static func resolved(_ animation: Animation, reduceMotion: Bool) -> Animation? {
      reduceMotion ? nil : animation
    }
  }
}

private struct BasaltAnimationModifier<Value: Equatable>: ViewModifier {
  let animation: Animation
  let value: Value
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    // swiftlint:disable:next raw_animation - this is what basaltAnimation is made of
    content.animation(Theme.Motion.resolved(animation, reduceMotion: reduceMotion), value: value)
  }
}

extension View {
  /// SwiftUI's `animation(_:value:)`, standing still under Reduce Motion.
  public func basaltAnimation(_ animation: Animation, value: some Equatable) -> some View {
    modifier(BasaltAnimationModifier(animation: animation, value: value))
  }
}
