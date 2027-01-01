import Foundation
import Testing
import __NAME__Fakes
import __NAME__Kit

/// What a start of the app opens.
@MainActor
struct RestartTests {
  private func link(_ id: Item.ID) throws -> ItemLink {
    let url = try #require(URL(string: "__SCHEME__://item/\(id)"))
    return try #require(ItemLink(url))
  }

  @Test("A restart brings back the open item, and a closed one stays closed")
  func restart() async throws {
    try await withSession { session in
      let store = MemoryItemStore()
      let model = ItemsModel(store: store, session: session)
      await model.load()
      #expect(model.selection == nil)
      let id = try #require(model.items.last?.id)
      model.select(id)

      let next = ItemsModel(store: store, session: session)
      await next.load()
      #expect(next.selection == id)
      next.select(nil)

      let last = ItemsModel(store: store, session: session)
      await last.load()
      #expect(last.selection == nil)
    }
  }

  @Test("A link wins over the item of the last run, also when it comes before the items are read")
  func linkWins() async throws {
    try await withSession { session in
      let store = MemoryItemStore()
      let items = await store.items
      session.selection = items[0].id
      let model = ItemsModel(store: store, session: session)
      model.open(try link(items[1].id))
      await model.load()
      #expect(model.selection == items[1].id)
      #expect(session.selection == items[1].id)

      model.open(try link(items[2].id))
      #expect(model.selection == items[2].id)
    }
  }

  @Test("A link to an item that is gone says so and leaves the open item")
  func brokenLink() async throws {
    try await withSession { session in
      let model = ItemsModel(store: MemoryItemStore(), session: session)
      await model.load()
      model.select(model.items.first?.id)
      model.open(try link(UUID()))
      #expect(model.isLinkBroken)
      #expect(model.selection == model.items.first?.id)
    }
  }

  @Test(
    "Another address is no link to an item",
    arguments: ["https://item/1", "__SCHEME__://item/1", "__SCHEME__://item"])
  func otherAddress(text: String) throws {
    #expect(ItemLink(try #require(URL(string: text))) == nil)
  }
}
