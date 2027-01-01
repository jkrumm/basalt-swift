import Foundation
import Observation

/// The list, the search and the selected item.
@MainActor
@Observable
public final class ItemsModel {
  public enum Phase: Equatable, Sendable {
    case loading, ready
    /// The items could not be read, and why.
    case failed(String)
  }

  public private(set) var phase = Phase.loading
  public private(set) var items: [Item] = []
  public private(set) var editor: ItemEditor?
  /// Why the last new item was not added.
  public private(set) var addFailure: String?
  // __IF_IOS__
  /// A link named an item that is not there.
  public private(set) var isLinkBroken = false
  /// A link that came before the items were read.
  private var waitingLink: ItemLink?
  // __END__
  public var searchText = ""
  public private(set) var isSearching = false

  /// Editors the user has left before their last edit was stored.
  private var unsettled: [Item.ID: ItemEditor] = [:]
  private let store: any ItemStore
  private let session: Session

  public init(store: any ItemStore, session: Session) {
    self.store = store
    self.session = session
  }

  public var selection: Item.ID? { editor?.id }

  /// The items the list shows.
  public var matches: [Item] {
    let text = searchText.trimmingCharacters(in: .whitespaces)
    guard !text.isEmpty else { return items }
    return items.filter { $0.title.localizedStandardContains(text) || $0.note.localizedStandardContains(text) }
  }

  /// Reads the items and selects the one of the last run.
  public func load() async {
    phase = .loading
    do {
      items = try await store.load()
      phase = .ready
      select(session.selection)
      // __IF_IOS__
      if let waitingLink { open(waitingLink) }
      // __END__
    } catch {
      phase = .failed(error.localizedDescription)
    }
  }

  public func select(_ id: Item.ID?) {
    guard id != selection else { return }
    if let editor { unsettled[editor.id] = editor }
    unsettled = unsettled.filter { !$0.value.isSettled }
    editor = id.flatMap { unsettled[$0] ?? makeEditor($0) }
    session.selection = selection
  }

  // __IF_IOS__
  /// Opens the item of a link, which wins over the one of the last run.
  public func open(_ link: ItemLink) {
    guard phase == .ready else {
      waitingLink = link
      return
    }
    waitingLink = nil
    isLinkBroken = !items.contains { $0.id == link.id }
    if !isLinkBroken { select(link.id) }
  }

  public func dismissBrokenLink() {
    isLinkBroken = false
  }

  // __END__
  public func add() async {
    let item = Item(title: "New item")
    do {
      try await store.save(item)
      addFailure = nil
      items.append(item)
      endSearch()
      select(item.id)
    } catch {
      addFailure = error.localizedDescription
    }
  }

  public func dismissAddFailure() {
    addFailure = nil
  }

  /// The save of this item's last edit failed.
  public func isRefused(_ id: Item.ID) -> Bool {
    let candidate = editor?.id == id ? editor : unsettled[id]
    return candidate?.failure != nil
  }

  public func startSearch() {
    isSearching = true
  }

  public func endSearch() {
    isSearching = false
    searchText = ""
  }

  /// Saves what waits, before the app quits. False when an edit could not be saved.
  public func flush() async -> Bool {
    let editors = Array(unsettled.values) + [editor].compactMap { $0 }
    for editor in editors { await editor.flush() }
    return editors.allSatisfy(\.isSettled)
  }

  private func makeEditor(_ id: Item.ID) -> ItemEditor? {
    guard let item = items.first(where: { $0.id == id }) else { return nil }
    return ItemEditor(item) { [store, weak self] item in
      try await store.save(item)
      await self?.stored(item)
    }
  }

  private func stored(_ item: Item) {
    guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
    items[index] = item
  }
}
