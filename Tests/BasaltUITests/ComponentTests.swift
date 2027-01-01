import BasaltUITesting
import SwiftUI
import Testing

@testable import BasaltCore
@testable import BasaltUI

struct StatusColorTests {
  @Test("Each status colour reads on white, the panel and a dark window (WCAG 4.5:1)", arguments: ColorSet.allCases)
  func statusContrast(set: ColorSet) {
    let pairs = [
      ("good", BasaltTokens.Status.good), ("warn", BasaltTokens.Status.warn), ("bad", BasaltTokens.Status.bad),
      ("neutral", BasaltTokens.Ink.inkMuted),
    ]
    let window = RGBA(hex: set.isDark ? 0x1E1E1E : 0xFFFFFF)
    for (name, pair) in pairs {
      for surface in [window, set.color(of: BasaltTokens.Surface.card)] {
        let ratio = ThemeTokenTests.contrast(set.color(of: pair), surface)
        #expect(ratio >= 4.5, "\(name) in \(set.rawValue) is \(ratio):1")
      }
    }
  }

  @Test("Reduce Motion stops the animation")
  func reducedMotion() {
    #expect(Theme.Motion.resolved(Theme.Motion.selection, reduceMotion: true) == nil)
    #expect(Theme.Motion.resolved(Theme.Motion.selection, reduceMotion: false) == Theme.Motion.selection)
  }

  @Test("A Mac text role is a system text style")
  func macTextStyles() {
    #expect(Theme.MacTextRole.allCases.map(\.textStyle) == [.subheadline, .body, .title3, .title2])
  }

  @Test("VoiceOver hears what the symbol shows, then the text")
  func spoken() {
    for kind in StatusKind.allCases {
      #expect(kind.spoken("x").hasSuffix("x"))
      #expect((kind.spoken("x") == "x") == (kind == .neutral))
    }
  }
}

#if os(macOS)
  @MainActor
  struct ComponentTests {
    private func size(_ view: some View, _ density: BasaltDensity) -> CGSize {
      NSHostingView(rootView: view.environment(\.basaltDensity, density)).fittingSize
    }

    private func drawnSize(_ view: some View, scale: CGFloat? = nil) -> CGSize {
      let text = view.fixedSize()
      guard let scale else { return NSHostingView(rootView: text).fittingSize }
      return NSHostingView(rootView: text.environment(\.macTextScale, scale)).fittingSize
    }

    @Test("A Mac role is the system's style at scale 1 and larger above it", arguments: Theme.MacTextRole.allCases)
    func macTextScale(role: Theme.MacTextRole) {
      let text = Text("A line of text that is long enough to measure")
      let system = drawnSize(text.font(.system(role.textStyle, weight: .regular)))
      #expect(drawnSize(text.macFont(role)) == system)
      #expect(drawnSize(text.macFont(role), scale: 1) == system)
      let scaled = drawnSize(text.macFont(role), scale: 1.4)
      #expect(scaled.width > system.width * 1.2)
      #expect(scaled.height > system.height)
    }

    // Above 1 macFont draws from this size, at 1 from the text style: a difference would make the text jump.
    @Test("A Mac role's point size is its text style's", arguments: Theme.MacTextRole.allCases)
    func macPointSize(role: Theme.MacTextRole) {
      let text = Text("A line of text that is long enough to measure")
      let style = drawnSize(text.font(.system(role.textStyle, weight: .regular)))
      let points = drawnSize(text.font(.system(size: role.pointSize, weight: .regular)))
      #expect(abs(points.width - style.width) <= style.width * 0.02)
    }

    @Test("A basalt role keeps its size at scale 1 and is larger above it", arguments: Theme.TextRole.allCases)
    func themeTextScale(role: Theme.TextRole) {
      let text = Text("A line of text that is long enough to measure")
      let base = drawnSize(text.font(.system(size: role.baseSize, weight: .regular)))
      #expect(drawnSize(text.themeFont(role)) == base)
      #expect(drawnSize(text.themeFont(role), scale: 1) == base)
      #expect(drawnSize(text.themeFont(role), scale: 1.4).width > base.width * 1.2)
    }

    @Test("A caller's font wins over the timer's body role", arguments: [BasaltDensity.desktop, .touch])
    func timerFont(density: BasaltDensity) {
      let start = Date(timeIntervalSince1970: 0)
      let timer = ElapsedTimerText(start: start, frozenAt: start + 754).fixedSize()
      let body: Font = density == .desktop ? .system(.body) : .system(size: Theme.TextRole.body.baseSize)
      let plain = size(timer, density)
      #expect(plain == size(timer.font(body), density))
      for styled in [size(timer.font(.system(size: 40)), density), size(timer.themeFont(.display), density)] {
        #expect(styled.width > plain.width)
        #expect(styled.height > plain.height)
      }
      #expect(size(timer.macFont(.caption), density).width < plain.width)
      // The digits stay one width in the caller's font: 11:11 takes the room of 12:34.
      let narrow = ElapsedTimerText(start: start, frozenAt: start + 671).fixedSize()
      #expect(size(narrow.font(.system(size: 40)), density) == size(timer.font(.system(size: 40)), density))
    }

    @Test("A label and a strip take room at both densities", arguments: [BasaltDensity.desktop, .touch])
    func drawn(density: BasaltDensity) {
      for kind in StatusKind.allCases {
        let label = size(StatusLabel(kind, "Saved"), density)
        #expect(label.width > 0)
        #expect(label.height > 0)
        let strip = size(NoticeStrip(kind, "Saved"), density)
        #expect(strip.width > 0)
        #expect(strip.height >= 28)
      }
    }

    @Test("An empty text draws nothing", arguments: [BasaltDensity.desktop, .touch])
    func empty(density: BasaltDensity) {
      #expect(size(StatusLabel(.bad, ""), density).height == 0)
      #expect(size(NoticeStrip(.bad, "", dismiss: {}), density).height == 0)
    }

    @Test("A Mac's dismiss button is big enough to hit and leaves the strip its height")
    func dismissTarget() async throws {
      let strip = NoticeStrip(.warn, "Text", dismiss: {})
      #expect(size(strip, .desktop).height == Theme.Spacing.noticeHeight)
      let hosted = HostedView(strip.environment(\.basaltDensity, .desktop), width: 320, height: 60)
      defer { hosted.close() }
      try await hosted.settle()
      let found = try accessibilityFindings(in: hosted)
      #expect(found == [], "\(found)")
    }

    @Test("A trailing closure is the strip's actions")
    func trailingClosure() {
      let strip = NoticeStrip(.warn, "Offline") { Button("Retry") {} }
      #expect(!(type(of: strip) == NoticeStrip<EmptyView>.self))
    }
  }
#endif
