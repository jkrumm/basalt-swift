import SwiftUI
import Synchronization

/// Records the values an animation passes through, frame by frame, so a test can see a jump, or motion where none may be.
///
/// Put `motionProbe(_:value:)` on the view under test, below the modifier that animates, host it (`HostedView`), change
/// the value, change it back before the animation ends, and call `expectNoJump(distance:)`.
public final class MotionProbe: Sendable {
  private struct Sample {
    let value: Double
    let time: ContinuousClock.Instant
  }

  private let samples = Mutex<[Sample]>([])

  public init() {}

  /// What was drawn, oldest first, a value that did not change once.
  public var values: [Double] { samples.withLock { $0.map(\.value) } }

  /// Forgets what came before, such as the value the view appeared with, and keeps the last value as the start.
  public func restart() {
    samples.withLock { samples in
      samples = samples.suffix(1).map { Sample(value: $0.value, time: .now) }
    }
  }

  func record(_ value: Double) {
    samples.withLock { samples in
      if samples.last?.value != value { samples.append(Sample(value: value, time: .now)) }
    }
  }

  /// Fails when the value moved further between two frames than motion does: more than a third of `distance`, or after a
  /// late frame more than ten times the distance a second. So a busy machine can hide a jump behind a late frame.
  ///
  /// - Parameter distance: how far the change under test moves the value.
  public func expectNoJump(distance: Double) throws {
    let samples = samples.withLock { $0 }
    guard samples.count > 1 else { throw HelperFailure("the value never moved") }
    for (before, after) in zip(samples, samples.dropFirst()) {
      let seconds = (after.time - before.time) / .seconds(1)
      let allowed = abs(distance) * max(0.35, 10 * seconds)
      if abs(after.value - before.value) > allowed {
        throw HelperFailure("jumped from \(before.value) to \(after.value) in one frame")
      }
    }
  }

  /// Fails when the value passed through anything but the given ones: motion under Reduce Motion.
  public func expectStill(at allowed: [Double]) throws {
    let between = values.filter { value in !allowed.contains { abs($0 - value) < 0.001 } }
    guard between.isEmpty else {
      throw HelperFailure("moved through \(between.count) values in between, such as \(between[between.count / 2])")
    }
  }
}

/// A shape, because SwiftUI asks a shape for its path at every frame it draws, with and without an animation.
private struct MotionProbeShape: Shape {
  let probe: MotionProbe
  var value: Double

  var animatableData: Double {
    get { value }
    set { value = newValue }
  }

  func path(in rect: CGRect) -> Path {
    probe.record(value)
    return Path()
  }
}

extension View {
  /// Records `value` into the probe at every frame it is drawn with.
  public func motionProbe(_ probe: MotionProbe, value: Double) -> some View {
    background(MotionProbeShape(probe: probe, value: value))
  }

  /// Sets what the system's Reduce Motion setting tells the views. For tests only.
  public func reduceMotion(forTesting isOn: Bool) -> some View {
    environment(\._accessibilityReduceMotion, isOn)
  }
}
