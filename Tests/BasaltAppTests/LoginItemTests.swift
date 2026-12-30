#if os(macOS)
  import BasaltUI
  import Foundation
  import ServiceManagement
  import SwiftUI
  import Testing

  @testable import BasaltApp

  @MainActor
  struct LoginItemTests {
    private struct Refusal: LocalizedError {
      var errorDescription: String? { "Operation not permitted" }
    }

    /// Throws like macOS does when the user has switched the item off in System Settings.
    private struct WaitingItem: LoginItem {
      func state() -> LoginItemState { .requiresApproval }
      func setEnabled(_ enabled: Bool) throws -> LoginItemState { throw Refusal() }
    }

    private func model(_ item: any LoginItem) -> LoginItemModel {
      let model = LoginItemModel(item)
      model.refresh()
      return model
    }

    @Test("Approval pending reads as on, with the note")
    func pending() {
      let model = model(InMemoryLoginItem(registered: .requiresApproval))
      model.setEnabled(true)
      #expect(model.state.isOn)
      #expect(model.note != nil)
      #expect(model.error == nil)
    }

    @Test("An app that never registered is off, without a note or an error")
    func neverRegistered() {
      let model = model(InMemoryLoginItem(.notFound))
      #expect(!model.state.isOn)
      #expect(model.note == nil)
      #expect(model.error == nil)
    }

    @Test("A register that throws shows why, and the switch stays off")
    func throwing() throws {
      let model = model(InMemoryLoginItem(.notFound, failure: Refusal()))
      model.setEnabled(true)
      #expect(!model.state.isOn)
      #expect(try #require(model.error).contains("Operation not permitted"))
      model.refresh()
      #expect(model.error != nil, "reading the same state again keeps the error")
    }

    @Test("An unregister that throws leaves the switch on, with the error")
    func throwingOff() {
      let model = model(InMemoryLoginItem(.enabled, failure: Refusal()))
      model.setEnabled(false)
      #expect(model.state.isOn)
      #expect(model.error != nil)
    }

    @Test("A register that throws but waits for approval has the note, not an error")
    func throwingWhilePending() {
      let model = model(WaitingItem())
      model.setEnabled(true)
      #expect(model.note != nil)
      #expect(model.error == nil)
    }

    @Test("A register without effect is an error too")
    func silentRefusal() {
      let model = model(InMemoryLoginItem(.notFound, registered: .notFound))
      model.setEnabled(true)
      #expect(!model.state.isOn)
      #expect(model.error != nil)
    }

    @Test("A change in System Settings is read again and ends an old error")
    func changedOutside() throws {
      let item = InMemoryLoginItem(.notFound, registered: .notFound)
      let model = model(item)
      model.setEnabled(true)
      #expect(model.error != nil)
      _ = try item.setEnabled(false)
      model.refresh()
      #expect(model.state == .notRegistered)
      #expect(model.error == nil)
    }

    @Test("Each answer of macOS has its state")
    func mapping() {
      let pairs: [(SMAppService.Status, LoginItemState)] = [
        (.enabled, .enabled), (.requiresApproval, .requiresApproval), (.notRegistered, .notRegistered),
        (.notFound, .notFound),
      ]
      for (status, state) in pairs { #expect(SMAppServiceLoginItem.map(status) == state) }
    }

    @Test("The row grows by its note and by its error")
    func rowHeight() {
      func height(_ model: LoginItemModel) -> CGFloat {
        NSHostingView(rootView: VStack { LoginItemRow(model: model) }.frame(width: 400)).fittingSize.height
      }
      let plain = height(model(InMemoryLoginItem()))
      let failed = model(InMemoryLoginItem(failure: Refusal()))
      failed.setEnabled(true)
      #expect(plain > 0)
      #expect(height(model(InMemoryLoginItem(.requiresApproval))) > plain)
      #expect(height(failed) > plain)
    }
  }
#endif
