import BasaltApp
import BasaltUITesting
import Foundation
import SwiftUI
import __NAME__Fakes
import __NAME__Kit
import __NAME__UI

/// The pictures of each window. A window without one fails a test.
@MainActor
enum Pictures {
  static func of(_ window: AppWindow) -> [SnapshotVariant] {
    switch window {
    case .popover:
      [
        SnapshotVariant("popover", width: 280, surface: .popover) {
          PopoverView(model: await model(), open: { _ in }, quit: {}).appRoot()
        }
      ]
    case .main:
      [
        main("main") { await model { $0.select($0.items.first?.id) } },
        main("main-empty") { await model(MemoryItemStore([])) },
        main("main-search") {
          await model {
            $0.startSearch()
            $0.searchText = "book"
          }
        },
        main("main-not-saved") {
          await model(MemoryItemStore(refusesSave: true)) {
            $0.select($0.items.first?.id)
            $0.editor?.draft.title = "Welcome back"
            _ = await $0.flush()
          }
        },
        main("main-unreadable") { await model(MemoryItemStore(refusesLoad: true)) },
      ]
    case .settings:
      [
        SnapshotVariant("settings", width: 420, title: "__NAME__ Settings") {
          SettingsView(loginItem: InMemoryLoginItem()).appRoot()
        }
      ]
    // __IF_GALLERY__
    case .gallery:
      // One picture for each component, named after it, and the window itself.
      [SnapshotVariant("window-gallery", width: 720, height: 560, title: "Gallery") { GalleryView().appRoot() }]
        + Gallery.entries.map { entry in
          SnapshotVariant("gallery-\(entry.id)", width: 420) { GalleryEntryView(entry: entry).appRoot() }
        }
    // __END__
    }
  }

  private static func main(_ name: String, model: @escaping @MainActor () async -> ItemsModel) -> SnapshotVariant {
    SnapshotVariant(name, width: 820, smallestWidth: 560, height: 420, title: "__NAME__") {
      MainView(model: await model()).appRoot()
    }
  }

  private static func model(
    _ store: MemoryItemStore = MemoryItemStore(), prepare: @MainActor (ItemsModel) async -> Void = { _ in }
  ) async -> ItemsModel {
    // A domain of its own for each picture, which nothing outlives.
    let suite = "snapshot-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite) ?? .standard
    defer { defaults.removePersistentDomain(forName: suite) }
    let model = ItemsModel(store: store, session: Session(defaults: defaults))
    await model.load()
    await prepare(model)
    return model
  }
}
