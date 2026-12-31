import Observation

/// How often an observed property that `value` reads changed while `during` ran: how often a view that reads the same
/// would redraw. Two writes in one turn count as two, although SwiftUI may draw them as one.
///
///     let count = await changes(of: { model.title }, during: { await model.reload() })
///     #expect(count == 1)
///
/// An `@Observable` class tells nobody about an equal value written to an `Equatable` or a class property, so that write
/// counts nothing. It does count for every other type, such as an array of values that are not `Equatable`.
///
/// `during` returns only once the writes it causes are made; a task it leaves running is not waited for. Write the
/// observed properties on the main actor.
@MainActor
public func changes<Value>(
  of value: @escaping @MainActor () -> Value, during: () async throws -> Void
) async rethrows -> Int {
  let tracking = ChangeTracking(value)
  tracking.arm()
  defer { tracking.stop() }
  try await during()
  return tracking.count
}

/// Observation reports once, before the value is set, so each report arms the next one at once.
@MainActor
private final class ChangeTracking<Value> {
  private let value: @MainActor () -> Value
  private(set) var count = 0
  private var isStopped = false

  init(_ value: @escaping @MainActor () -> Value) {
    self.value = value
  }

  func arm() {
    withObservationTracking {
      _ = value()
    } onChange: { [weak self] in
      MainActor.assumeIsolated {
        guard let self, !self.isStopped else { return }
        self.count += 1
        self.arm()
      }
    }
  }

  func stop() {
    isStopped = true
  }
}
