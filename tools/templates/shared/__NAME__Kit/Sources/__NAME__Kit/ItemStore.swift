import Foundation

/// Where the items are kept. The app takes `FileItemStore`, tests and pictures a fake.
public protocol ItemStore: Sendable {
  func load() async throws -> [Item]
  /// Adds the item, or replaces the one with its id. Returns once it is stored.
  func save(_ item: Item) async throws
}

/// The items in one JSON file.
public actor FileItemStore: ItemStore {
  private let file: URL

  public init(file: URL) {
    self.file = file
  }

  /// A missing file is an empty list; one that cannot be read is an error.
  public func load() throws -> [Item] {
    let data: Data
    do {
      data = try Data(contentsOf: file)
    } catch CocoaError.fileReadNoSuchFile {
      return []
    }
    return try JSONDecoder().decode([Item].self, from: data)
  }

  /// Reads the file first, so one that cannot be read is never written over.
  public func save(_ item: Item) throws {
    var items = try load()
    if let index = items.firstIndex(where: { $0.id == item.id }) {
      items[index] = item
    } else {
      items.append(item)
    }
    try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try JSONEncoder().encode(items).write(to: file, options: .atomic)
  }
}
