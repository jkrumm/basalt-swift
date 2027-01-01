import Foundation
import __NAME__Kit

/// A store that touches no file. It can refuse to read or to save, as a full disk would.
public actor MemoryItemStore: ItemStore {
  public struct Refused: LocalizedError {
    public var errorDescription: String? { "The disk is full." }
  }

  public private(set) var items: [Item]
  private var refusesLoad: Bool
  private var refusesSave: Bool

  public init(_ items: [Item] = Item.samples, refusesLoad: Bool = false, refusesSave: Bool = false) {
    self.items = items
    self.refusesLoad = refusesLoad
    self.refusesSave = refusesSave
  }

  public func load() throws -> [Item] {
    if refusesLoad { throw Refused() }
    return items
  }

  public func save(_ item: Item) throws {
    if refusesSave { throw Refused() }
    items = items.filter { $0.id != item.id } + [item]
  }

  /// The disk has room again.
  public func recover() {
    refusesLoad = false
    refusesSave = false
  }
}

extension Item {
  public static let samples = [
    Item(title: "Welcome", note: "Select an item to edit it. Changes are saved while you type."),
    Item(title: "Packing list", note: "Charger, notebook, rain jacket"),
    Item(title: "Book to read", note: "The one about bridges"),
  ]
}
