import BasaltUITesting
import Testing
import __NAME__Fakes
import __NAME__Kit

/// A fault that only shows after many visits.
@MainActor
struct GrowthTests {
  @Test("Opening and leaving an item many times keeps no editor alive")
  func growth() async throws {
    try await withSession { session in
      let model = ItemsModel(store: MemoryItemStore(), session: session)
      await model.load()
      let id = try #require(model.items.first?.id)
      try await visitsDoNotGrow {
        model.select(id)
        let editor = try #require(model.editor)
        model.select(nil)
        return editor
      }
    }
  }
}
