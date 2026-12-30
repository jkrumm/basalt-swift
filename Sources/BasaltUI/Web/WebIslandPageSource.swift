import Foundation

/// One answer to a page's request, with the Content-Security-Policy it is served under.
public struct WebIslandResponse: Sendable {
  public var body: Data
  public var contentType: String
  public var contentSecurityPolicy: String

  public init(body: Data, contentType: String, contentSecurityPolicy: String) {
    self.body = body
    self.contentType = contentType
    self.contentSecurityPolicy = contentSecurityPolicy
  }
}

/// Where an island's pages come from. The source is asked for flat file names only: a path with a slash, `.` or `..` never
/// reaches it. It answers each with its own policy, so an app that serves HTML it did not write sets a stricter one there,
/// without scripts: a script's `click()` on a link would leave the island.
public protocol WebIslandPageSource: Sendable {
  /// `nil` is a 404.
  func response(for name: String) -> WebIslandResponse?
}

/// Bundled pages: they run their own scripts and styles and connect nowhere.
public struct WebIslandBundleSource: WebIslandPageSource {
  private let bundle: Bundle
  private let folder: String?
  public let contentSecurityPolicy: String

  public init(bundle: Bundle, folder: String? = nil, scheme: String = WebIslandConfiguration.defaultScheme) {
    self.bundle = bundle
    self.folder = folder
    contentSecurityPolicy = Self.policy(scheme: scheme)
  }

  public static func policy(scheme: String) -> String {
    "default-src 'none'; connect-src 'none'; script-src \(scheme):; style-src \(scheme):; img-src \(scheme): data:; "
      + "font-src \(scheme):; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
  }

  public func response(for name: String) -> WebIslandResponse? {
    guard Self.isFlatFileName(name),
      let url = bundle.url(forResource: name, withExtension: nil, subdirectory: folder),
      let body = try? Data(contentsOf: url)
    else { return nil }
    return WebIslandResponse(
      body: body, contentType: Self.contentType(forExtension: url.pathExtension),
      contentSecurityPolicy: contentSecurityPolicy)
  }

  /// No separators, not `.` or `..`: nothing that could leave the folder.
  static func isFlatFileName(_ name: String) -> Bool {
    guard !name.isEmpty, name != ".", name != ".." else { return false }
    return name.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "_" || $0 == "-") }
  }

  static func contentType(forExtension ext: String) -> String {
    switch ext.lowercased() {
    case "html": "text/html; charset=utf-8"
    case "js": "text/javascript; charset=utf-8"
    case "css": "text/css; charset=utf-8"
    case "json": "application/json; charset=utf-8"
    case "svg": "image/svg+xml"
    case "png": "image/png"
    case "woff2": "font/woff2"
    default: "application/octet-stream"
    }
  }
}
