import SwiftUI

/// Which addresses a tapped link may open. A link hides its target behind its label, so a file, a network share or another
/// app's scheme never reaches the system unless the app names it.
public struct WebLinkPolicy: Sendable {
  private static let webSchemes: Set<String> = ["http", "https", "mailto", "tel"]

  private let schemes: Set<String>

  public init(extraSchemes: Set<String> = []) {
    schemes = Self.webSchemes.union(extraSchemes.map { $0.lowercased() })
  }

  public func opens(_ url: URL) -> Bool {
    guard let scheme = url.scheme?.lowercased() else { return false }
    return schemes.contains(scheme)
  }
}

extension View {
  /// Every SwiftUI link below this view opens only what `policy` allows; any other is dropped without a word.
  public func webLinks(_ policy: WebLinkPolicy) -> some View {
    environment(\.openURL, OpenURLAction { url in policy.opens(url) ? .systemAction : .discarded })
  }
}
