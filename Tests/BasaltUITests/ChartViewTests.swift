#if os(macOS)
  import AppKit
  import SwiftUI
  import Testing

  @testable import BasaltUI

  /// The bundled chart page in a real island. On the Mac only, like the other page tests.
  @MainActor
  @Suite(.serialized)
  struct ChartViewTests {
    private final class Reports {
      var directives: [String] = []
    }

    /// Posts what the policy refuses, from the bridge world.
    private static let reportViolations = """
      document.addEventListener("securitypolicyviolation", (event) =>
        window.__islandPost({ type: "csp", directive: event.effectiveDirective }));
      """

    private func fixture() throws -> ChartPayload {
      let url = try #require(Bundle.module.url(forResource: "chart", withExtension: "json", subdirectory: "Chart"))
      return try JSONDecoder().decode(ChartPayload.self, from: Data(contentsOf: url))
    }

    @available(macOS 26, *)
    private func wait(
      _ what: String, sourceLocation: SourceLocation = #_sourceLocation, until condition: () async -> Bool
    ) async throws {
      let deadline = ContinuousClock.now + .seconds(120)
      while ContinuousClock.now < deadline {
        if await condition() { return }
        try await Task.sleep(for: .milliseconds(50))
      }
      try #require(Bool(false), "timed out waiting for \(what)", sourceLocation: sourceLocation)
    }

    @available(macOS 26, *)
    private func read(_ island: WebIsland, _ expression: String) async -> String? {
      try? await island.page.callJavaScript("return String(\(expression))", contentWorld: .page) as? String
    }

    /// The drawn marks of one kind: elements with a size, so an empty frame does not count.
    @available(macOS 26, *)
    private func marks(_ island: WebIsland, _ selector: String) async -> Int {
      let count = """
        [...document.querySelectorAll(".basalt-chart svg \(selector)")]
          .filter((mark) => mark.getBBox().width > 0 && mark.getBBox().height > 0).length
        """
      return Int(await read(island, count) ?? "") ?? 0
    }

    @Test("The fixture decodes, and encodes a gap as null")
    func payload() throws {
      let payload = try fixture()
      #expect(payload.version == 1)
      #expect(payload.kind == .line)
      #expect(payload.series.map(\.name) == ["Done", "Failed"])
      #expect(payload.series[1].points[1] == ChartPayload.Point(x: "Tue", y: nil))
      #expect(payload.json.contains(#""y":null"#))
      #expect(try JSONDecoder().decode(ChartPayload.self, from: Data(payload.json.utf8)) == payload)
    }

    @Test("The bundled page draws the fixture in light and dark, and the policy refuses nothing else")
    func renders() async throws {
      guard #available(macOS 26, *) else { return }
      let reports = Reports()
      var payload = try fixture()
      let island = ChartView.island(payloadJSON: payload.json, bridgeScripts: [Self.reportViolations])
      island.onMessage = { reports.directives.append($0.json) }
      defer { island.teardown() }
      try await wait("the render") { island.renderCount == 1 }
      #expect(island.failure == nil)

      let ink = "getComputedStyle(document.body).color"
      var inks: [String] = []
      for scheme in [ColorScheme.light, .dark] {
        island.setAppearance(WebIslandAppearance(colorScheme: scheme))
        let theme = scheme == .dark ? "dark" : "light"
        try await wait("the \(theme) root") { await read(island, "document.documentElement.dataset.theme") == theme }
        try await wait("the lines, \(theme)") { await marks(island, "path[data-ts-key*=':segment:']") >= 2 }
        inks.append(await read(island, ink) ?? "")
      }
      #expect(Set(inks).count == 2)
      #expect(await read(island, "getComputedStyle(document.querySelector('.basalt-chart svg')).display") == "block")

      payload.kind = .bar
      island.render(payloadJSON: payload.json)
      try await wait("the second render") { island.renderCount == 2 }
      // Seven values and one gap; the bar of the one zero has no height.
      try await wait("the bars") { await marks(island, "rect[data-ts-key^='bars:']") == 6 }
      // The engine writes its svg's style through innerHTML, which the policy may report; nothing else may appear.
      let engineStyle = #"{"directive":"style-src-attr","type":"csp"}"#
      #expect(Set(reports.directives).isSubset(of: [engineStyle]))
      // WebKit does not report that write today, so prove that a refusal is heard and that the policy holds.
      reports.directives = []
      let probe = """
        (document.body.insertAdjacentHTML("beforeend", '<i style="color: rgb(255, 0, 0)">x</i>'),
          getComputedStyle(document.body.lastElementChild).color)
        """
      let colour = await read(island, probe)
      #expect(colour != nil && colour != "rgb(255, 0, 0)")
      try await wait("the refusal") { reports.directives == [engineStyle] }
      island.render(payloadJSON: #"{"version":9}"#)
      try await wait("the notice") { await read(island, "document.querySelectorAll('.notice').length") == "1" }
      #expect(await read(island, "document.querySelectorAll('.basalt-chart').length") == "0")
      #expect(island.failure == nil)
    }
  }
#endif
