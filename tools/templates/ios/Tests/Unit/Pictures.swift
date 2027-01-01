import BasaltUITesting
import SwiftUI
import __NAME__Fakes
import __NAME__Kit
import __NAME__UI

/// The pictures of every screen. A new screen gets a line here.
@MainActor
enum Pictures {
  /// A whole screen of a current iPhone. A view without a height is as tall as its content.
  private static let screen: CGFloat = 874

  static var all: [SnapshotVariant] {
    [
      items("list") { await ItemsModel.inMemory() },
      items("list-empty") { await ItemsModel.inMemory(MemoryItemStore([])) },
      items("list-unreadable") { await ItemsModel.inMemory(MemoryItemStore(refusesLoad: true)) },
      items("item") { await ItemsModel.inMemory { $0.select($0.items.first?.id) } },
      items("item-not-saved") {
        await ItemsModel.inMemory(MemoryItemStore(refusesSave: true)) {
          $0.select($0.items.first?.id)
          $0.editor?.draft.title = "Welcome back"
          _ = await $0.flush()
        }
      },
      SnapshotVariant("settings", height: screen) { SettingsView().appRoot() },
    ]
      // __IF_GALLERY__
      // One for each component, named after it, and the list of them.
      + [SnapshotVariant("screen-gallery", height: screen) { NavigationStack { GalleryView() }.appRoot() }]
      + Gallery.entries.map { entry in
        SnapshotVariant("gallery-\(entry.id)") { GalleryEntryView(entry: entry).appRoot() }
      }
    // __END__
  }

  private static func items(_ name: String, model: @escaping @MainActor () async -> ItemsModel) -> SnapshotVariant {
    SnapshotVariant(name, height: screen) { ItemsView(model: await model()).appRoot() }
  }
}
