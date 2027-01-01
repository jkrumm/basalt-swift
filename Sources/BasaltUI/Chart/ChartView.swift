import SwiftUI

/// A line or bar chart drawn by basalt-ui in a `WebIsland`, as tall as its content, in the host's scheme and contrast.
@available(macOS 26, iOS 26, *)
public struct ChartView: View {
  private let json: String

  public init(_ payload: ChartPayload) {
    json = payload.json
  }

  public var body: some View {
    WebIslandView(payloadJSON: json) { appearance in
      Self.island(payloadJSON: json, appearance: appearance)
    }
  }

  static func island(
    payloadJSON: String, appearance: WebIslandAppearance = WebIslandAppearance(), bridgeScripts: [String] = []
  ) -> WebIsland {
    WebIsland(
      page: "index.html", configuration: WebIslandConfiguration(bundle: .module, folder: "Chart"),
      payloadJSON: payloadJSON, appearance: appearance, placeholderHeight: 240, bridgeScripts: bridgeScripts)
  }
}
