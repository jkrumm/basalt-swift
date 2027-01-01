import SwiftUI

/// A running time: counts up from `start` on its own (`Text(timerInterval:)`, so a Live Activity needs no ticking
/// state). With `frozenAt` it stands still at that instant: a paused recording, and a test. It is set in the body role; a
/// font the caller sets on it or around it (`.font`, `.themeFont`, `.macFont`) is drawn instead.
public struct ElapsedTimerText: View {
  private let start: Date
  private let frozenAt: Date?
  @Environment(\.font) private var callerFont
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  public init(start: Date, frozenAt: Date? = nil) {
    self.start = start
    self.frozenAt = frozenAt
  }

  public var body: some View {
    Group {
      if callerFont == nil {
        time.densityFont(touch: .body, desktop: .body)
      } else {
        time
      }
    }
    .monospacedDigit()
    .contentTransition(reduceMotion ? .identity : .numericText())
  }

  private var time: Text {
    Text(
      timerInterval: start...max(start, frozenAt ?? .distantFuture), pauseTime: frozenAt, countsDown: false,
      showsHours: false
    )
  }
}
