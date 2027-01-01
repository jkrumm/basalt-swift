import BasaltUITesting
import Foundation
import Testing
import __NAME__Fakes
import __NAME__Kit

/// Faults of saving: a save that fails, and two edits that race.
@MainActor
struct SavingTests {
  private let first = Item(title: "First")
  private var second: Item { Item(id: first.id, title: "Second") }

  private func editor(_ gate: GatedWrite<Item>) -> ItemEditor {
    ItemEditor(Item(id: first.id, title: ""), quietTime: nil) { try await gate.write($0) }
  }

  @Test("Two quick edits end on the second one")
  func quickEdits() async throws {
    let gate = GatedWrite<Item>()
    let editor = editor(gate)
    try await gate.secondEditWins(first, then: second, set: { editor.draft = $0 }, shown: { editor.draft })
  }

  @Test("A failed save keeps what was typed")
  func failedSave() async throws {
    let gate = GatedWrite<Item>()
    let editor = editor(gate)
    try await gate.failedEditKeepsInput(
      first, then: second, set: { editor.draft = $0 }, kept: { editor.failure == nil ? nil : editor.draft })
  }

  @Test("A failed save is still there after another item was selected, and can be tried again")
  func failedSaveSurvivesSelection() async throws {
    try await withSession { session in
      let store = MemoryItemStore(refusesSave: true)
      let model = ItemsModel(store: store, session: session)
      await model.load()
      let id = try #require(model.items.first?.id)
      model.select(id)
      model.editor?.draft.title = "Typed"
      #expect(await model.flush() == false)

      model.select(model.items.last?.id)
      #expect(model.isRefused(id))
      #expect(await model.flush() == false)

      model.select(id)
      #expect(model.editor?.draft.title == "Typed")
      await store.recover()
      model.editor?.retry()
      #expect(await model.flush())
      #expect(await store.items.contains { $0.id == id && $0.title == "Typed" })
      #expect(model.items.first?.title == "Typed")
    }
  }

  @Test("A file that cannot be read is an error, and a save leaves it as it is")
  func unreadableFile() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "items.json")
    let broken = Data("not json".utf8)
    try broken.write(to: file)
    let store = FileItemStore(file: file)
    await #expect(throws: DecodingError.self) { try await store.load() }
    await #expect(throws: DecodingError.self) { try await store.save(first) }
    #expect(try Data(contentsOf: file) == broken)
  }

  @Test("What was saved is read again")
  func roundTrip() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let file = folder.appending(path: "items.json")
    #expect(try await FileItemStore(file: file).load().isEmpty)
    try await FileItemStore(file: file).save(first)
    try await FileItemStore(file: file).save(second)
    #expect(try await FileItemStore(file: file).load() == [second])
  }
}
