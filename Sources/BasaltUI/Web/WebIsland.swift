import Foundation
import Observation
import SwiftUI
import WebKit
import os

/// One sandboxed web page inside a native app: it sizes itself, takes the host's appearance and loads without a network.
///
/// The page comes from the app's `WebIslandPageSource` under a custom scheme, in a non-persistent data store, and
/// navigation is filtered. A bridge script in an isolated content world sets the appearance on the root element, measures
/// the document and reports its height. The page's own `window.<bridge name>.render(payload)` receives the data.
@available(macOS 26, iOS 26, *)
@MainActor
@Observable
public final class WebIsland {
  /// The web page. An app may call into it; the island owns its loading.
  @ObservationIgnored public let page: WebPage
  /// The document may scroll. An island that does not is as tall as its content.
  @ObservationIgnored public let isScrollable: Bool
  /// The measured height of the document.
  public private(set) var height: CGFloat
  /// The page is loaded and measured, and the latest payload is on its way to it.
  public private(set) var isReady = false
  /// Why the page could not be shown, or why it could not render the latest payload.
  public private(set) var failure: String?
  /// Counts the payloads the page has rendered and been measured after.
  public private(set) var renderCount = 0

  /// Receives what the app's own bridge scripts post.
  @ObservationIgnored public var onMessage: (@MainActor (WebIslandMessage) -> Void)?

  @ObservationIgnored let external = WebIslandExternalLinks()
  @ObservationIgnored private let logger: Logger
  @ObservationIgnored private let bridgeName: String
  @ObservationIgnored private let world: WKContentWorld
  @ObservationIgnored private let controller = WKUserContentController()
  @ObservationIgnored private let handler = WebIslandBridgeHandler()
  @ObservationIgnored private var appearance: WebIslandAppearance
  @ObservationIgnored private var root: WebIslandRoot
  @ObservationIgnored private var payload: String?
  /// The document that already has the root values and the payload; a followed link or a reload brings a new one.
  @ObservationIgnored private var readyDocument: String?
  @ObservationIgnored private var loadTask: Task<Void, Never>?
  /// The last call into the page; each waits for the one before, so they arrive in the order they were made.
  @ObservationIgnored private var lastCall: Task<Void, Never>?
  @ObservationIgnored private var isTornDown = false

  /// - Parameters:
  ///   - name: The flat file name the page source is asked for, such as `chart.html`.
  ///   - payloadJSON: The JSON for the page's renderer, sent once it is ready; `nil` for a page without one.
  ///   - root: Variables and attributes for the root element.
  ///   - scrollable: The document may scroll, for a full-screen island.
  ///   - placeholderHeight: The height until the page has measured itself.
  ///   - bridgeScripts: The app's own scripts for the isolated bridge world. They post with `window.__islandPost`.
  ///   - openExternal: Where a followed link goes; the view's `openURL` when `nil`.
  public init(
    page name: String, configuration: WebIslandConfiguration, payloadJSON: String? = nil,
    appearance: WebIslandAppearance = WebIslandAppearance(), root: WebIslandRoot = WebIslandRoot(),
    scrollable: Bool = false, placeholderHeight: CGFloat = 120, bridgeScripts: [String] = [],
    openExternal: (@MainActor (URL) -> Void)? = nil
  ) {
    payload = payloadJSON
    self.appearance = appearance
    self.root = root
    isScrollable = scrollable
    height = placeholderHeight
    bridgeName = configuration.bridgeName
    world = WKContentWorld.world(name: "\(configuration.bridgeName)-bridge")
    logger = Logger(subsystem: configuration.loggerSubsystem, category: "web-island")

    var web = WebPage.Configuration()
    web.websiteDataStore = .nonPersistent()
    web.upgradeKnownHostsToHTTPS = false
    web.userContentController = controller
    let urlScheme = URLScheme(configuration.scheme)
    if let urlScheme {
      web.urlSchemeHandlers[urlScheme] = WebIslandSchemeHandler(
        scheme: configuration.scheme, source: configuration.source)
    }
    external.app = openExternal
    page = WebPage(
      configuration: web,
      navigationDecider: WebIslandNavigationDecider(
        scheme: configuration.scheme, links: WebLinkPolicy(extraSchemes: configuration.linkSchemes),
        external: external))
    #if DEBUG
      page.isInspectable = true
    #else
      page.isInspectable = false
    #endif

    handler.receive = { [weak self] body in self?.receive(body) }
    controller.add(handler, contentWorld: world, name: bridgeName)
    let bridge = WebIslandBridgeScript.source(bridgeName: bridgeName, scrollable: scrollable)
    for source in [bridge] + bridgeScripts {
      controller.addUserScript(
        WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: world))
    }

    if urlScheme == nil {
      failure = "the scheme \(configuration.scheme) cannot be used"
    } else if let url = WebIslandSchemeHandler.url(scheme: configuration.scheme, page: name),
      configuration.source.response(for: name) != nil
    {
      load(url)
    } else {
      failure = "no page \(name)"
    }
  }

  isolated deinit {
    teardown()
  }

  /// Stops loading and releases the controller's hold on the handler. Safe to call twice.
  public func teardown() {
    guard !isTornDown else { return }
    isTornDown = true
    loadTask?.cancel()
    lastCall?.cancel()
    controller.removeScriptMessageHandler(forName: bridgeName, contentWorld: world)
    controller.removeAllUserScripts()
    handler.receive = nil
  }

  /// Hands the page new data, without a reload. Before the page is ready, the latest payload waits for it.
  public func render(payloadJSON: String) {
    payload = payloadJSON
    if isReady { pushPayload() }
  }

  public func setAppearance(_ appearance: WebIslandAppearance) {
    guard appearance != self.appearance else { return }
    self.appearance = appearance
    if isReady { pushRoot() }
  }

  /// Replaces the app's variables and attributes on the root element.
  public func setRoot(_ root: WebIslandRoot) {
    guard root != self.root else { return }
    self.root = root
    if isReady { pushRoot() }
  }

  /// Asks the page for its current height. The page reports on its own; this is the fallback for a throttled one.
  public func refreshHeight() async {
    guard !isTornDown else { return }
    let result = try? await page.callJavaScript(
      "return window.__islandMeasure ? [window.__islandMeasure(), window.__islandDocument] : null",
      contentWorld: world)
    guard let answer = result as? [Any], let value = (answer.first as? NSNumber)?.doubleValue,
      let document = answer.last as? String
    else { return }
    reported(height: value)
    // A page that answered is up even if its animation frames are throttled and `ready` never came. With a payload, only
    // once its renderer is there: the push would be lost otherwise.
    guard document != readyDocument else { return }
    if payload != nil {
      let renderer = try? await page.callJavaScript(
        "return typeof window[name] === 'object'", arguments: ["name": bridgeName], contentWorld: .page)
      guard (renderer as? Bool) == true else { return }
    }
    becomeReady(document: document)
  }

  /// The page's content as an image; `nil` when it cannot be captured.
  public func exportImage() async -> CGImage? {
    guard !isTornDown,
      let data = try? await page.exported(as: .image(region: .contents, allowTransparentBackground: true)),
      let source = CGImageSourceCreateWithData(data as CFData, nil)
    else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
  }

  // MARK: Private

  private func receive(_ body: Any) {
    guard let object = body as? [String: Any], let type = object["type"] as? String else { return }
    switch type {
    case "height":
      if let value = (object["value"] as? NSNumber)?.doubleValue { reported(height: value) }
    case "ready":
      if let document = object["document"] as? String { becomeReady(document: document) }
    default:
      if let message = WebIslandMessage(body: body) { onMessage?(message) }
    }
  }

  private func reported(height value: Double) {
    guard value >= 1, abs(value - height) >= 1 else { return }
    height = value
  }

  private func becomeReady(document: String) {
    guard document != readyDocument, !isTornDown else { return }
    readyDocument = document
    isReady = true
    pushRoot()
    pushPayload()
  }

  private func load(_ url: URL) {
    loadTask = Task { [weak self, page] in
      do {
        for try await _ in page.load(url) {}
      } catch {
        guard !Task.isCancelled else { return }
        self?.fail(String(describing: error))
        return
      }
      await self?.refreshHeight()
    }
  }

  private func enqueue(_ call: @escaping @MainActor (WebIsland) async -> Void) {
    lastCall = Task { [weak self, previous = lastCall] in
      await previous?.value
      guard let self, !self.isTornDown else { return }
      await call(self)
    }
  }

  private func pushRoot() {
    enqueue { island in
      let root = island.root.applying(island.appearance)
      do {
        _ = try await island.page.callJavaScript(
          "window.__islandApply({ variables, attributes })",
          arguments: ["variables": root.variables, "attributes": root.attributes], contentWorld: island.world)
      } catch {
        island.logger.error("root not set: \(String(describing: error), privacy: .public)")
      }
    }
  }

  private func pushPayload() {
    guard let payload else { return }
    enqueue { island in
      do {
        let rendered = try await island.page.callJavaScript(
          """
          if (!window[name]) return false;
          await window[name].render(JSON.parse(payload));
          return true;
          """, arguments: ["name": island.bridgeName, "payload": payload], contentWorld: .page)
        guard (rendered as? Bool) == true else { return island.fail("the page has no renderer") }
      } catch {
        return island.fail(String(describing: error))
      }
      // The page changed: measure it now, in case no rendering update comes to tell the observers.
      await island.refreshHeight()
      island.failure = nil
      island.renderCount += 1
    }
  }

  private func fail(_ reason: String) {
    logger.error("\(reason, privacy: .public)")
    failure = reason
  }
}
