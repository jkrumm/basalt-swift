import Foundation

public struct Item: Codable, Equatable, Identifiable, Sendable {
  public let id: UUID
  public var title: String
  public var note: String

  public init(id: UUID = UUID(), title: String, note: String = "") {
    self.id = id
    self.title = title
    self.note = note
  }
}
