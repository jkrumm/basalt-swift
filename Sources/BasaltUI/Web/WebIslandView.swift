import SwiftUI
import WebKit

/// Shows a `WebIsland`: transparent, no gestures of its own, as tall as its content unless the island scrolls. It hands the
/// island the colour scheme and contrast it is drawn in. The frame around it is the app's.
@available(macOS 26, iOS 26, *)
public struct WebIslandView: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.openURL) private var openURL

  private let given: WebIsland?
  private let make: ((WebIslandAppearance) -> WebIsland)?
  private let payloadJSON: String?
  private let root: WebIslandRoot?
  /// Made on first appearance, not in `init`: SwiftUI builds a view value on every update and a web page is not cheap.
  @State private var made: WebIsland?

  /// An island the app holds. Its payload and root are the app's to set.
  public init(_ island: WebIsland) {
    given = island
    make = nil
    payloadJSON = nil
    root = nil
  }

  /// An island the view makes when it first appears and keeps.
  /// - Parameters:
  ///   - payloadJSON: Rendered again on the loaded page whenever it changes.
  ///   - root: Set again whenever it changes.
  ///   - make: Makes the island in the appearance it is first drawn in.
  public init(
    payloadJSON: String? = nil, root: WebIslandRoot? = nil, make: @escaping (WebIslandAppearance) -> WebIsland
  ) {
    given = nil
    self.make = make
    self.payloadJSON = payloadJSON
    self.root = root
  }

  private var appearance: WebIslandAppearance {
    WebIslandAppearance(colorScheme: colorScheme, contrast: contrast)
  }

  public var body: some View {
    Group {
      if let island = given ?? made {
        WebView(island.page)
          .webViewContentBackground(.hidden)
          .webViewBackForwardNavigationGestures(.disabled)
          .webViewMagnificationGestures(.disabled)
          .webViewLinkPreviews(.disabled)
          .scrollDisabled(!island.isScrollable)
          .modifier(InlineScrollPassthrough(isInline: !island.isScrollable))
          .frame(height: island.isScrollable ? nil : island.height)
          .onAppear { connect(island) }
          .onChange(of: appearance) { _, appearance in island.setAppearance(appearance) }
          .onChange(of: payloadJSON) { _, json in if let json { island.render(payloadJSON: json) } }
          .onChange(of: root) { _, root in if let root { island.setRoot(root) } }
          .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await island.refreshHeight() }
          }
          // Another island in the same place is connected anew.
          .id(ObjectIdentifier(island))
      } else {
        Color.clear.frame(height: 1)
      }
    }
    .onAppear {
      if given == nil, made == nil { made = make?(appearance) }
    }
  }

  private func connect(_ island: WebIsland) {
    // The action, not `self`: the island outlives a body.
    let open = openURL
    island.external.system = { open($0) }
    island.setAppearance(appearance)
    if let root { island.setRoot(root) }
    if let payloadJSON { island.render(payloadJSON: payloadJSON) }
  }
}

/// An island as tall as its content has nothing to scroll: the Mac hands its vertical scrolling to the view around it.
@available(macOS 26, iOS 26, *)
private struct InlineScrollPassthrough: ViewModifier {
  let isInline: Bool

  func body(content: Content) -> some View {
    if isInline {
      content.webIslandScrollPassthrough()
    } else {
      content
    }
  }
}
