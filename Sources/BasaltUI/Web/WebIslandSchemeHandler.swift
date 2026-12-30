import Foundation
import WebKit

/// Serves `<scheme>://app/<name>` from the app's page source, so nothing loads over the network.
@available(macOS 26, iOS 26, *)
struct WebIslandSchemeHandler: URLSchemeHandler {
  static let host = "app"

  let scheme: String
  let source: any WebIslandPageSource

  static func url(scheme: String, page name: String) -> URL? {
    guard WebIslandBundleSource.isFlatFileName(name) else { return nil }
    return URL(string: "\(scheme)://\(host)/\(name)")
  }

  struct Answer {
    var status: Int
    var headers: [String: String]
    var body: Data
  }

  func answer(for url: URL?) -> Answer {
    guard let url, url.scheme?.lowercased() == scheme.lowercased(), url.host()?.lowercased() == Self.host else {
      return notFound
    }
    // The decoded path keeps a trailing slash and turns `%2F` into one, so neither passes as a flat name.
    let name = String(url.path(percentEncoded: false).dropFirst())
    guard WebIslandBundleSource.isFlatFileName(name), let response = source.response(for: name) else {
      return notFound
    }
    return Answer(
      status: 200, headers: headers(type: response.contentType, policy: response.contentSecurityPolicy),
      body: response.body)
  }

  func reply(for request: URLRequest) -> AsyncThrowingStream<URLSchemeTaskResult, any Error> {
    let answer = answer(for: request.url)
    return AsyncThrowingStream { continuation in
      if let url = request.url,
        let response = HTTPURLResponse(
          url: url, statusCode: answer.status, httpVersion: "HTTP/1.1", headerFields: answer.headers)
      {
        continuation.yield(.response(response))
        continuation.yield(.data(answer.body))
      }
      continuation.finish()
    }
  }

  private func headers(type: String, policy: String) -> [String: String] {
    [
      "Content-Type": type,
      "Content-Security-Policy": policy,
      "X-Content-Type-Options": "nosniff",
      "Cache-Control": "no-store",
    ]
  }

  private var notFound: Answer {
    Answer(
      status: 404, headers: headers(type: "text/plain; charset=utf-8", policy: "default-src 'none'"),
      body: Data("Not found".utf8))
  }
}
