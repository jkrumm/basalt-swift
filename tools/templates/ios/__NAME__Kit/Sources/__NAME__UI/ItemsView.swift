import BasaltUI
import SwiftUI
import __NAME__Kit

/// The whole app: the list with its search, the open item above it, and Settings in a sheet.
public struct ItemsView: View {
  @Bindable private var model: ItemsModel
  @State private var showsSettings = false
  /// The item whose screen has appeared.
  @State private var shownItem: Item.ID?

  public init(model: ItemsModel) {
    self.model = model
  }

  public var body: some View {
    NavigationStack(path: path) {
      list
        .navigationTitle("__NAME__")
        .navigationDestination(for: Item.ID.self) { id in
          ItemView(editor: model.editor).id(id).onAppear { shownItem = id }
        }
        .toolbar {
          ToolbarItem(placement: .topBarLeading) {
            Button("Settings", systemImage: "gearshape") { showsSettings = true }
          }
          ToolbarItem(placement: .primaryAction) {
            Button("New item", systemImage: "plus") { Task { await model.add() } }
              .disabled(model.phase != .ready)
          }
        }
    }
    .sheet(isPresented: $showsSettings) { SettingsView() }
    // An alert, because the link may come while an item covers the list.
    .alert("The item of this link is not here.", isPresented: isLinkBroken) { Button("OK") {} }
    .onOpenURL { url in
      guard let link = ItemLink(url) else { return }
      showsSettings = false
      model.open(link)
    }
  }

  /// The open item is the model's selection, so it comes back after a restart.
  private var path: Binding<[Item.ID]> {
    Binding(get: { model.selection.map { [$0] } ?? [] }, set: { model.select($0.last) })
  }

  /// The alert waits for the screen of the open item: SwiftUI drops a screen that is pushed together with an alert, and a
  /// start from a link would not bring the item back.
  private var isLinkBroken: Binding<Bool> {
    Binding(
      get: { model.isLinkBroken && (model.selection == nil || model.selection == shownItem) },
      set: { if !$0 { model.dismissBrokenLink() } })
  }

  private var list: some View {
    List(model.matches) { item in
      NavigationLink(value: item.id) { ItemRow(item: item, isRefused: model.isRefused(item.id)) }
        .listRowBackground(Theme.Surface.panel)
    }
    .scrollContentBackground(.hidden)
    .background(Theme.Surface.background)
    .searchable(
      text: $model.searchText,
      isPresented: Binding(
        get: { model.isSearching }, set: { if $0 { model.startSearch() } else { model.endSearch() } })
    )
    .overlay { placeholder }
    .safeAreaInset(edge: .top, spacing: 0) { notices }
  }

  @ViewBuilder private var placeholder: some View {
    if model.phase == .loading {
      ProgressView()
    } else if model.phase == .ready, model.matches.isEmpty {
      if model.items.isEmpty {
        ContentUnavailableView("No items yet", systemImage: "square.stack")
      } else {
        ContentUnavailableView.search(text: model.searchText)
      }
    }
  }

  private var notices: some View {
    VStack(spacing: 0) {
      if case .failed(let reason) = model.phase {
        NoticeStrip(.bad, "The items could not be read. \(reason)") {
          Button("Try again") { Task { await model.load() } }
        }
      }
      if let failure = model.addFailure {
        NoticeStrip(.bad, "The new item was not added. \(failure)", dismiss: { model.dismissAddFailure() })
      }
    }
    // The strip's colour would run up behind the bar.
    .clipped()
  }
}

private struct ItemRow: View {
  let item: Item
  let isRefused: Bool

  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: Theme.Spacing.hair) {
        Text(item.title.isEmpty ? "Untitled" : item.title).themeFont(.body)
        if !item.note.isEmpty {
          Text(item.note).themeFont(.footnote).foregroundStyle(Theme.Ink.muted)
        }
      }
      .lineLimit(2)
      if isRefused {
        Spacer()
        Image(systemName: "exclamationmark.triangle.fill")
          .foregroundStyle(Theme.Status.warn)
          .accessibilityLabel("Not saved")
      }
    }
  }
}

/// The open item. It keeps its editor while the screen slides away, when the model has already let go of it.
private struct ItemView: View {
  @State private var editor: ItemEditor?

  init(editor: ItemEditor?) {
    _editor = State(initialValue: editor)
  }

  var body: some View {
    if let editor { ItemFields(editor: editor) }
  }
}

private struct ItemFields: View {
  @Bindable var editor: ItemEditor

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: Theme.Spacing.md) {
        TextField("Title", text: $editor.draft.title, axis: .vertical)
          .themeFont(.title, weight: .semibold)
          .accessibilityLabel("Title")
        TextField("Note", text: $editor.draft.note, axis: .vertical)
          .themeFont(.body)
          .accessibilityLabel("Note")
      }
      .padding(Theme.Spacing.screenMargin)
    }
    .safeAreaInset(edge: .top, spacing: 0) {
      if let failure = editor.failure {
        NoticeStrip(.bad, "Your change is not saved. \(failure)") {
          Button("Try again") { editor.retry() }
        }
        .clipped()
      }
    }
    .background(Theme.Surface.background)
    .navigationBarTitleDisplayMode(.inline)
  }
}
