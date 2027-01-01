import Foundation
import __NAME__Kit

extension ItemsModel {
  /// A loaded model for one picture, in the state `prepare` gives it.
  public static func inMemory(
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
