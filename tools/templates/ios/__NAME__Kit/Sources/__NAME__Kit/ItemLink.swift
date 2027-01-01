import Foundation

/// A link that opens one item: `__SCHEME__://item/<id>`.
public struct ItemLink: Equatable, Sendable {
  public let id: Item.ID

  /// Nil for every other address.
  public init?(_ url: URL) {
    guard url.scheme?.lowercased() == "__SCHEME__", url.host() == "item", url.pathComponents.count == 2,
      let id = UUID(uuidString: url.lastPathComponent)
    else { return nil }
    self.id = id
  }
}
