import BasaltUITesting
import SwiftUI
import Testing
import __NAME__Fakes
import __NAME__Kit
import __NAME__UI

/// Faults of moving around: the focus after a search, growth over many visits, and what a restart brings back.
@MainActor
@Suite(.serialized)
struct VisitTests {
  @Test("Closing the search returns the keyboard focus to where it was")
  func focusAfterSearch() async throws {
    try await withSession { session in
      let model = ItemsModel(store: MemoryItemStore(), session: session)
      await model.load()
      model.select(model.items.first?.id)
      let hosted = HostedView(MainView(model: model).appRoot(), width: 820, height: 540)
      defer { hosted.close() }
      try await hosted.settle()
      let title = try #require(textField("Title", in: hosted.window.contentView))
      #expect(hosted.window.makeFirstResponder(title))
      try await focusReturns(in: hosted, open: { model.startSearch() }, close: { model.endSearch() })
    }
  }

  private func textField(_ placeholder: String, in view: NSView?) -> NSTextField? {
    guard let view else { return nil }
    if let field = view as? NSTextField, field.placeholderString == placeholder { return field }
    return view.subviews.lazy.compactMap { textField(placeholder, in: $0) }.first
  }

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

  @Test("A restart brings back the selection and the open windows")
  func restart() async throws {
    try await withSession { session in
      #expect(session.openWindows == [.main])
      let store = MemoryItemStore()
      let model = ItemsModel(store: store, session: session)
      await model.load()
      let id = try #require(model.items.last?.id)
      model.select(id)
      session.opened(.settings)
      session.opened(.main)
      session.isFrozen = true
      session.closed(.main)

      let next = ItemsModel(store: store, session: session)
      await next.load()
      #expect(next.selection == id)
      #expect(session.openWindows == [.settings, .main])

      session.isFrozen = false
      session.closed(.main)
      session.closed(.settings)
      #expect(session.openWindows.isEmpty)
    }
  }
}
