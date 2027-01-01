#if os(macOS)
  import BasaltUI
  import BasaltUITesting
  import Observation
  import SwiftUI
  import Testing

  @MainActor
  @Observable
  private final class Switch {
    var isOn = false
  }

  private enum Motion {
    case basalt, ignoresTheSetting, snapsBack
  }

  private struct Dot: View {
    let state: Switch
    let motion: Motion
    let probe: MotionProbe

    var body: some View {
      let position = state.isOn ? 100.0 : 0
      let dot = Circle().frame(width: 20, height: 20).offset(x: position).motionProbe(probe, value: position)
      switch motion {
      case .basalt: dot.basaltAnimation(Theme.Motion.selection, value: state.isOn)
      // swiftlint:disable:next raw_animation - the broken view the probe must catch
      case .ignoresTheSetting: dot.animation(Theme.Motion.selection, value: state.isOn)
      // Animates forward and snaps back.
      // swiftlint:disable:next raw_animation - the broken view the probe must catch
      case .snapsBack: dot.animation(state.isOn ? .linear(duration: 1) : nil, value: state.isOn)
      }
    }
  }

  /// Serialized: each test watches frames, which another hosted window would delay.
  @MainActor
  @Suite(.serialized)
  struct MotionProbeTests {
    /// Switches on and back off before the animation ends.
    private func reversal(_ motion: Motion, reduceMotion: Bool) async throws -> MotionProbe {
      let state = Switch()
      let probe = MotionProbe()
      let hosted = HostedView(Dot(state: state, motion: motion, probe: probe).reduceMotion(forTesting: reduceMotion))
      defer { hosted.close() }
      try await hosted.settle()
      probe.restart()
      state.isOn = true
      // Turns around once the change is on screen, however late the machine draws it.
      let deadline = ContinuousClock.now + .seconds(3)
      while !probe.values.contains(where: { $0 > 0 }), ContinuousClock.now < deadline {
        try await hosted.settle(for: .milliseconds(20))
      }
      try await hosted.settle(for: .milliseconds(150))
      state.isOn = false
      try await hosted.settle(for: .seconds(1))
      return probe
    }

    @Test("A spring turns around without a jump")
    func noJump() async throws {
      let probe = try await reversal(.basalt, reduceMotion: false)
      try probe.expectNoJump(distance: 100)
      #expect(probe.values.count > 5)
    }

    // A frame that comes a tenth of a second late excuses the snap, as the machine's load decides, so such a run is run
    // again. A probe that catches no snap fails all of them.
    @Test("A value that snaps back mid-way is caught")
    func jump() async throws {
      var failure = ""
      for _ in 0..<10 where !failure.hasPrefix("jumped") {
        let probe = try await reversal(.snapsBack, reduceMotion: false)
        do { try probe.expectNoJump(distance: 100) } catch { failure = "\(error)" }
      }
      #expect(failure.hasPrefix("jumped"))
    }

    @Test("basaltAnimation stands still under Reduce Motion")
    func still() async throws {
      let probe = try await reversal(.basalt, reduceMotion: true)
      try probe.expectStill(at: [0, 100])
      #expect(probe.values.contains(100))
    }

    @Test("Motion that ignores the setting is caught")
    func ignoresTheSetting() async throws {
      let probe = try await reversal(.ignoresTheSetting, reduceMotion: true)
      #expect(throws: HelperFailure.self) { try probe.expectStill(at: [0, 100]) }
    }
  }
#endif
