import BasaltApp
import Observation

/// One item while it is edited. An edit shows at once and is saved after a short pause in the typing.
@MainActor
@Observable
public final class ItemEditor: Identifiable {
  public let id: Item.ID
  private let saving: LatestWrite<Item>

  public init(
    _ item: Item, quietTime: Duration? = .milliseconds(500), write: @escaping @Sendable (Item) async throws -> Void
  ) {
    id = item.id
    saving = LatestWrite(item, quietTime: quietTime, write: write)
  }

  /// What the fields show. After a failed save that is still what the user typed.
  public var draft: Item {
    get { saving.failure?.refused ?? saving.value }
    set { saving.set(newValue) }
  }

  /// Why the last edit is not saved.
  public var failure: String? { saving.failure?.error.localizedDescription }

  /// Everything typed is stored.
  public var isSettled: Bool { !saving.isSaving && saving.failure == nil }

  public func retry() {
    saving.retry()
  }

  /// Saves what waits, without the pause.
  public func flush() async {
    await saving.flush()
  }
}
