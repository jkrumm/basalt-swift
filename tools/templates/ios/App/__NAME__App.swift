import SwiftUI
import UIKit
import __NAME__Kit
import __NAME__UI

/// Builds the model from the real adapters and saves when the app leaves the screen.
@main
struct __NAME__App: App {
  @State private var model = ItemsModel(
    store: FileItemStore(file: .applicationSupportDirectory.appending(path: "items.json")),
    session: Session(defaults: .standard))
  @Environment(\.scenePhase) private var scenePhase

  var body: some Scene {
    WindowGroup {
      ItemsView(model: model).appRoot().task { await model.load() }
    }
    .onChange(of: scenePhase) {
      if scenePhase == .background { BackgroundSave().run(model) }
    }
  }
}

/// Asks for the time to save what was typed last, before the system stops the app.
@MainActor
private final class BackgroundSave {
  private var task = UIBackgroundTaskIdentifier.invalid

  func run(_ model: ItemsModel) {
    task = UIApplication.shared.beginBackgroundTask { self.end() }
    Task {
      // An edit that could not be saved stays in its field, with the reason.
      _ = await model.flush()
      end()
    }
  }

  private func end() {
    UIApplication.shared.endBackgroundTask(task)
    task = .invalid
  }
}
