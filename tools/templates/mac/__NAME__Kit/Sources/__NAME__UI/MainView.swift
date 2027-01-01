import BasaltUI
import SwiftUI
import __NAME__Kit

/// The main window: the list with its search, and the selected item.
public struct MainView: View {
  enum Field: Hashable {
    case list, search, title, note
  }

  @Bindable private var model: ItemsModel
  @FocusState private var focus: Field?
  /// Where the focus was before the search took it.
  @State private var focusBefore = Field.list

  public init(model: ItemsModel) {
    self.model = model
  }

  public var body: some View {
    NavigationSplitView {
      sidebar.navigationSplitViewColumnWidth(min: 180, ideal: 230)
    } detail: {
      detail
    }
    .frame(minWidth: 560, minHeight: 320)
    // Not `defaultFocus`: it takes the focus back from the search field.
    .task { focus = .list }
    .onChange(of: model.isSearching) {
      if model.isSearching { focusBefore = focus ?? .list } else { focus = focusBefore }
    }
  }

  private var sidebar: some View {
    List(model.matches, selection: Binding(get: { model.selection }, set: { model.select($0) })) { item in
      ItemRow(item: item, isRefused: model.isRefused(item.id))
    }
    .focused($focus, equals: .list)
    .overlay {
      if model.matches.isEmpty, model.phase == .ready {
        Text(model.items.isEmpty ? "No items yet" : "No matches").foregroundStyle(Theme.Ink.muted)
      }
    }
    .safeAreaInset(edge: .top) {
      if model.isSearching {
        TextField("Search", text: $model.searchText)
          .textFieldStyle(.roundedBorder)
          .focused($focus, equals: .search)
          .onAppear { focus = .search }
          .onExitCommand { model.endSearch() }
          .padding(.horizontal, Theme.Spacing.md)
      }
    }
    .toolbar {
      Button("Search", systemImage: "magnifyingglass") {
        if model.isSearching { model.endSearch() } else { model.startSearch() }
      }
      .keyboardShortcut("f")
      Button("New item", systemImage: "plus") { Task { await model.add() } }
        .keyboardShortcut("n")
        .disabled(model.phase != .ready)
    }
  }

  private var detail: some View {
    VStack(spacing: 0) {
      if let failure = model.addFailure {
        NoticeStrip(.bad, "The new item was not added. \(failure)", dismiss: { model.dismissAddFailure() })
      }
      switch model.phase {
      case .loading:
        ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
      case .failed(let reason):
        NoticeStrip(.bad, "The items could not be read. \(reason)") {
          Button("Try again") { Task { await model.load() } }
        }
        Spacer()
      case .ready:
        if let editor = model.editor {
          ItemView(editor: editor, focus: $focus).id(editor.id)
        } else {
          ContentUnavailableView("No item selected", systemImage: "square.stack")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(Theme.Surface.background)
  }
}

private struct ItemRow: View {
  let item: Item
  let isRefused: Bool

  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: Theme.Spacing.hair) {
        Text(item.title.isEmpty ? "Untitled" : item.title).macFont(.body)
        if !item.note.isEmpty {
          Text(item.note).macFont(.caption).foregroundStyle(Theme.Ink.muted)
        }
      }
      .lineLimit(1)
      if isRefused {
        Spacer()
        Image(systemName: "exclamationmark.triangle.fill")
          .foregroundStyle(Theme.Status.warn)
          .accessibilityLabel("Not saved")
      }
    }
    .padding(.vertical, Theme.Spacing.hair)
  }
}

private struct ItemView: View {
  @Bindable var editor: ItemEditor
  @FocusState.Binding var focus: MainView.Field?

  var body: some View {
    if let failure = editor.failure {
      NoticeStrip(.bad, "Your change is not saved. \(failure)") {
        Button("Try again") { editor.retry() }
      }
    }
    ScrollView {
      VStack(alignment: .leading, spacing: Theme.Spacing.md) {
        TextField("Title", text: $editor.draft.title)
          .macFont(.title, weight: .semibold)
          .focused($focus, equals: .title)
        TextField("Note", text: $editor.draft.note, axis: .vertical)
          .macFont(.body)
          .focused($focus, equals: .note)
      }
      .textFieldStyle(.plain)
      .padding(Theme.Spacing.gutter)
    }
  }
}
