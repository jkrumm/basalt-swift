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
