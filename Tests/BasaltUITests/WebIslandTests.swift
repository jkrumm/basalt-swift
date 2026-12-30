import Foundation
import SwiftUI
import Testing
import WebKit

@testable import BasaltUI

private let strictPolicy = "default-src 'none'; style-src 'unsafe-inline'"

/// An app's own source: one HTML document under its own policy.
private struct DocumentSource: WebIslandPageSource {
  func response(for name: String) -> WebIslandResponse? {
    guard name == "document" else { return nil }
    return WebIslandResponse(
      body: Data("<!doctype html><p style='height: 200px'>text</p><script>document.title = 'ran'</script>".utf8),
      contentType: "text/html; charset=utf-8", contentSecurityPolicy: strictPolicy)
  }
}

private let bundled = WebIslandConfiguration(bundle: .module, folder: "WebIsland")

struct WebIslandPolicyTests {
  @Test(
    "A path with a slash or .. is a 404",
    arguments: [
      "app/../page.html", "app/..", "app/sub/page.html", "app/page.html/", "app/%2E%2E", "app/..%2Fpage.html", "app/",
      "other/page.html",
    ])
  func pathsAreFlat(path: String) throws {
    guard #available(macOS 26, iOS 26, *) else { return }
    let handler = WebIslandSchemeHandler(scheme: bundled.scheme, source: bundled.source)
    let url = try #require(URL(string: "basalt-island://\(path)"))
    #expect(handler.answer(for: url).status == 404)
  }

  @Test("A page is answered with exactly the policy of its source")
  func ownPolicy() throws {
    guard #available(macOS 26, iOS 26, *) else { return }
    let handler = WebIslandSchemeHandler(scheme: "basalt-island", source: DocumentSource())
    let answer = handler.answer(for: URL(string: "basalt-island://app/document"))
    #expect(answer.status == 200)
    #expect(answer.headers["Content-Security-Policy"] == strictPolicy)
  }

  @Test("A bundled page connects nowhere")
  func bundledPolicy() throws {
    let response = try #require(bundled.source.response(for: "page.html"))
    #expect(response.contentSecurityPolicy.contains("connect-src 'none'"))
  }

  @Test("Only a followed link of an allowed scheme leaves the island")
  func navigation() throws {
    let web = try #require(URL(string: "https://example.com"))
    let app = try #require(URL(string: "notes:1"))
    let file = try #require(URL(string: "file:///tmp/x"))
    func decide(_ url: URL, followed: Bool = true, extra: Set<String> = []) -> WebIslandNavigationPolicy.Decision {
      WebIslandNavigationPolicy.decide(
        url: url, isLinkActivation: followed, scheme: "basalt-island", links: WebLinkPolicy(extraSchemes: extra))
    }
    #expect(decide(web) == .openExternally(web))
    #expect(decide(web, followed: false) == .cancel)
    #expect(decide(app) == .cancel)
    #expect(decide(app, extra: ["Notes"]) == .openExternally(app))
    #expect(decide(file) == .cancel)
  }

  @Test("The appearance is set on the root over the app's values")
  func appearance() {
    let root = WebIslandRoot(attributes: ["data-bare": "", "data-theme": "mine"])
      .applying(WebIslandAppearance(colorScheme: .dark, contrast: .increased))
    #expect(root.attributes == ["data-bare": "", "data-theme": "dark", "data-contrast": "more"])
    #expect(root.variables == ["color-scheme": "dark"])
  }
}

#if os(macOS)
  /// Real pages with no view attached. On the Mac only: in the iOS simulator's unhosted test process no page becomes ready.
  @MainActor
  @Suite(.serialized)
  struct WebIslandPageTests {
    private final class Received {
      var links: [URL] = []
      var messages: [WebIslandMessage] = []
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

    private func payload(_ title: String, rows: Int) -> String {
      let list = (0..<rows).map { "\"row \($0)\"" }.joined(separator: ",")
      return "{\"title\":\"\(title)\",\"rows\":[\(list)]}"
    }

    @Test("A bundled page loads, reports ready and a height, and renders again without a reload")
    func rendersTwice() async throws {
      guard #available(macOS 26, *) else { return }
      let island = WebIsland(page: "page.html", configuration: bundled, payloadJSON: payload("first", rows: 3))
      defer { island.teardown() }
      try await wait("the first render") { island.renderCount == 1 }
      #expect(island.isReady)
      #expect(island.failure == nil)
      try await wait("a height") { island.height > 150 }
      let first = island.height
      let loadedAt = await read(island, "document.documentElement.dataset.loadedAt")
      #expect(await read(island, "document.getElementById('title').textContent") == "first")

      island.render(payloadJSON: payload("second", rows: 8))
      try await wait("the second render") { island.renderCount == 2 }
      try await wait("a taller page") { island.height > first + 150 }
      #expect(await read(island, "document.getElementById('title').textContent") == "second")
      #expect(await read(island, "document.documentElement.dataset.loadedAt") == loadedAt)
      #expect(await island.exportImage() != nil)
    }

    @Test("A reloaded page gets the root values and the payload again")
    func reload() async throws {
      guard #available(macOS 26, *) else { return }
      let island = WebIsland(page: "page.html", configuration: bundled, payloadJSON: payload("kept", rows: 1))
      defer { island.teardown() }
      try await wait("the first render") { island.renderCount == 1 }
      let loadedAt = await read(island, "document.documentElement.dataset.loadedAt")
      _ = await read(island, "location.reload()")
      try await wait("the render on the new document") { island.renderCount == 2 }
      #expect(await read(island, "document.documentElement.dataset.loadedAt") != loadedAt)
      #expect(await read(island, "document.documentElement.dataset.theme") == "light")
      #expect(await read(island, "document.getElementById('title').textContent") == "kept")
    }

    @Test("A fetch from a bundled page is refused")
    func fetchRefused() async throws {
      guard #available(macOS 26, *) else { return }
      let island = WebIsland(page: "page.html", configuration: bundled)
      defer { island.teardown() }
      try await wait("ready") { island.isReady }
      try await wait("the verdict") { await read(island, "document.getElementById('net').textContent") != "checking" }
      #expect(await read(island, "document.getElementById('net').textContent") == "refused by connect-src")
    }

    @Test("The appearance and the app's root values reach the page, and its messages reach the app")
    func rootAndMessages() async throws {
      guard #available(macOS 26, *) else { return }
      let received = Received()
      let island = WebIsland(
        page: "page.html", configuration: bundled,
        root: WebIslandRoot(variables: ["--scale": "2"], attributes: ["data-bare": ""]),
        bridgeScripts: [
          "document.addEventListener('DOMContentLoaded', () => window.__islandPost({ type: 'hello', n: 1 }));"
        ],
        openExternal: { received.links.append($0) })
      island.onMessage = { received.messages.append($0) }
      defer { island.teardown() }
      try await wait("the message") { !received.messages.isEmpty }
      #expect(received.messages.first?.json == #"{"n":1,"type":"hello"}"#)
      try await wait("ready") { island.isReady }
      let html = "document.documentElement"
      try await wait("the root") { await read(island, "\(html).dataset.theme") == "light" }
      #expect(await read(island, "\(html).style.getPropertyValue('--scale')") == "2")
      #expect(await read(island, "\(html).hasAttribute('data-bare')") == "true")
      #expect(await read(island, "typeof window.__islandPost") == "undefined")

      island.setAppearance(WebIslandAppearance(colorScheme: .dark, contrast: .increased))
      island.setRoot(WebIslandRoot())
      try await wait("the dark root") { await read(island, "\(html).dataset.contrast") == "more" }
      try await wait("the removed values") { await read(island, "\(html).hasAttribute('data-bare')") == "false" }
      #expect(await read(island, "\(html).dataset.theme") == "dark")
      #expect(await read(island, "\(html).style.getPropertyValue('--scale')") == "")

      _ = await read(island, "document.getElementById('link').click()")
      try await wait("the link") { !received.links.isEmpty }
      #expect(received.links == [URL(string: "https://example.com/docs")!])
      #expect(island.page.url?.scheme == bundled.scheme)
    }

    @Test("A document from the app's source loads under its policy, so its script does not run")
    func documentSource() async throws {
      guard #available(macOS 26, *) else { return }
      let island = WebIsland(page: "document", configuration: WebIslandConfiguration(source: DocumentSource()))
      defer { island.teardown() }
      try await wait("ready") { island.isReady }
      try await wait("a height") { island.height > 200 }
      #expect(await read(island, "document.title") == "")
    }

    @Test("A page the source does not have is a failure")
    func missingPage() {
      guard #available(macOS 26, *) else { return }
      let island = WebIsland(page: "nothing.html", configuration: bundled)
      #expect(island.failure != nil)
      #expect(!island.isReady)
    }
  }
#endif
