import Foundation
import WebKit

/// What an island may navigate to. Only its own pages load inside it: a followed link leaves for the system's handler,
/// a redirect, a form or a script setting the location is refused. A script's `click()` on a link counts as following it, so
/// an app that serves HTML it did not write forbids scripts in that page's policy.
enum WebIslandNavigationPolicy {
  enum Decision: Equatable {
    case allow
    case cancel
    case openExternally(URL)
  }

  /// - Parameters:
  ///   - isLinkActivation: The navigation is a followed link.
  ///   - scheme: The island's own URL scheme.
  ///   - isMainFrame: A subframe loads only the island's own content and opens nothing outside.
  static func decide(
    url: URL?, isLinkActivation: Bool, scheme: String, links: WebLinkPolicy, isMainFrame: Bool = true
  ) -> Decision {
    guard let url, let target = url.scheme?.lowercased() else { return .cancel }
    if target == scheme.lowercased() { return .allow }
    if url.absoluteString == "about:blank" { return .allow }
    guard isMainFrame, isLinkActivation, links.opens(url) else { return .cancel }
    return .openExternally(url)
  }
}

/// Where the followed links of one island go. The navigation decider exists before the island does, so it holds this.
@MainActor
final class WebIslandExternalLinks {
  /// The app's own choice; it wins over `system`.
  var app: (@MainActor (URL) -> Void)?
  /// The `openURL` of the view that shows the island.
  var system: (@MainActor (URL) -> Void)?

  func open(_ url: URL) {
    (app ?? system)?(url)
  }
}

/// A navigation without a target frame is a new window (`target=_blank`): it counts as the main frame.
@available(macOS 26, iOS 26, *)
struct WebIslandNavigationDecider: WebPage.NavigationDeciding {
  let scheme: String
  let links: WebLinkPolicy
  let external: WebIslandExternalLinks

  @MainActor
  mutating func decidePolicy(
    for action: WebPage.NavigationAction, preferences: inout WebPage.NavigationPreferences
  ) async -> WKNavigationActionPolicy {
    let decision = WebIslandNavigationPolicy.decide(
      url: action.request.url, isLinkActivation: action.navigationType == .linkActivated, scheme: scheme,
      links: links, isMainFrame: action.target?.isMainFrame ?? true)
    switch decision {
    case .allow:
      return .allow
    case .cancel:
      return .cancel
    case .openExternally(let url):
      external.open(url)
      return .cancel
    }
  }
}
