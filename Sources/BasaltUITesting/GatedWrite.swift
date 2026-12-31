/// A fake write for the race between two quick edits. It ends only when the helper releases it, newest first, so a saver
/// that starts both writes at once gets its answers out of order, and `stored` holds what arrived last, as a server would.
///
/// Give `write` to the saver under test, then call one of the two checks, each on a new `GatedWrite`.
@MainActor
public final class GatedWrite<Value: Sendable & Equatable> {
  /// What the last write to succeed saved.
  public private(set) var stored: Value?
  private var running: [(value: Value, continuation: CheckedContinuation<Void, any Error>)] = []

  public init() {}

  public func write(_ value: Value) async throws {
    try await withCheckedThrowingContinuation { running.append((value, $0)) }
    stored = value
  }

  /// Makes two edits, releases the writes out of order and checks that the second one is stored and shown.
  ///
  /// - Parameters:
  ///   - set: the user's edit, as the view makes it.
  ///   - shown: what the view shows.
  public func secondEditWins(
    _ first: Value, then second: Value, set: (Value) -> Void, shown: () -> Value,
    patience: Duration = .seconds(5)
  ) async throws {
    set(first)
    set(second)
    try await release(until: { self.stored == second && shown() == second }, failing: nil, patience: patience)
    guard stored == second else { throw HelperFailure("stored \(describe(stored)), the last edit was \(second)") }
    guard shown() == second else { throw HelperFailure("shown \(shown()), the last edit was \(second)") }
  }

  /// Makes two edits, lets the write of the second one fail and checks that its input is still at hand.
  ///
  /// - Parameters:
  ///   - set: the user's edit, as the view makes it.
  ///   - kept: the input the user can still save: a draft in a field, a refused value behind a retry button. Nil when it is
  ///     gone.
  public func failedEditKeepsInput(
    _ first: Value, then second: Value, set: (Value) -> Void, kept: () -> Value?,
    patience: Duration = .seconds(5)
  ) async throws {
    var failed = false
    set(first)
    set(second)
    try await release(
      until: { failed && kept() == second },
      failing: { value in
        guard value == second else { return false }
        failed = true
        return true
      }, patience: patience)
    guard failed else { throw HelperFailure("the second edit, \(second), was never written") }
    guard kept() == second else {
      throw HelperFailure("the write of \(second) failed and the input is now \(describe(kept()))")
    }
  }

  private struct Refused: Error {}

  /// Releases the newest running write, again and again, until `done` holds and nothing has run for a moment, or until
  /// `patience` is over with nothing running. Writes get a moment to start before each release.
  private func release(until done: () -> Bool, failing: ((Value) -> Bool)?, patience: Duration) async throws {
    let clock = ContinuousClock()
    var deadline = clock.now + patience
    while true {
      try await Task.sleep(for: .milliseconds(200))
      if let write = running.popLast() {
        if failing?(write.value) == true {
          write.continuation.resume(throwing: Refused())
        } else {
          write.continuation.resume()
        }
        deadline = clock.now + patience
      } else if done() || clock.now >= deadline {
        return
      }
    }
  }

  private func describe(_ value: Value?) -> String {
    value.map { "\($0)" } ?? "nothing"
  }
}
