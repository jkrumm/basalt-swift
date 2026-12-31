import Synchronization

/// A clock that moves only by ``advance(by:patience:)`` and counts how often it woke its sleepers, so a test can hold the
/// code under test to a budget of wakeups: a count, which a busy machine does not change.
///
/// Give it to the code as its `Clock`, wait with ``started(_:patience:)`` until that code sleeps, then advance:
///
///     model.start()
///     try await clock.started(1)
///     await clock.advance(by: .seconds(3600))
///     #expect(clock.wakeups <= 4)
///
/// Code that starts its loop in a task has not slept yet when `start()` returns. Advanced at once, the clock would find
/// nobody and count nothing.
///
/// Its waits are limits in real time, so run its suite alone: beside suites that hold the main actor it counts short.
public final class ManualClock: Clock {
  public struct Instant: InstantProtocol {
    /// The time since the clock was made.
    public let offset: Duration

    public func advanced(by duration: Duration) -> Instant { Instant(offset: offset + duration) }
    public func duration(to other: Instant) -> Duration { other.offset - offset }
    public static func < (left: Instant, right: Instant) -> Bool { left.offset < right.offset }
  }

  private struct Sleeper {
    let deadline: Instant
    let continuation: CheckedContinuation<Void, any Error>
  }

  private struct Waiter {
    let count: Int
    let continuation: CheckedContinuation<Bool, Never>
  }

  private struct State {
    var now = Instant(offset: .zero)
    var wakeups = 0
    /// Every sleep that had to wait, ended ones included.
    var started = 0
    var nextID = 0
    var sleepers: [Int: Sleeper] = [:]
    var waiters: [Int: Waiter] = [:]
  }

  private let state = Mutex(State())

  public init() {}

  public var now: Instant { state.withLock { $0.now } }
  public var minimumResolution: Duration { .zero }
  /// The sleeps that ended because their time came. A cancelled sleep is not one.
  public var wakeups: Int { state.withLock { $0.wakeups } }

  public func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    try Task.checkCancellation()
    let id = newID()
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
        let (outcome, due) = state.withLock { state -> (Result<Void, any Error>?, [Waiter]) in
          if Task.isCancelled { return (.failure(CancellationError()), []) }
          if deadline <= state.now { return (.success(()), []) }
          state.sleepers[id] = Sleeper(deadline: deadline, continuation: continuation)
          state.started += 1
          let due = state.waiters.filter { $0.value.count <= state.started }
          for id in due.keys { state.waiters[id] = nil }
          return (nil, Array(due.values))
        }
        if let outcome { continuation.resume(with: outcome) }
        for waiter in due { waiter.continuation.resume(returning: true) }
      }
    } onCancel: {
      let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
      sleeper?.continuation.resume(throwing: CancellationError())
    }
  }

  /// Returns once `count` sleeps have started since the clock was made, ended ones included: the first one of a loop, or
  /// the one it goes to after an event.
  ///
  /// - Parameter patience: real time, after which it throws a `HelperFailure`.
  public func started(_ count: Int, patience: Duration = .seconds(5)) async throws {
    guard await reaches(count, patience: patience) else {
      let started = state.withLock { $0.started }
      throw HelperFailure("\(started) sleeps started, waited for \(count)")
    }
  }

  /// Moves the time forward and wakes every sleeper that falls due, in the order of the deadlines, one at a time. After
  /// each it waits for the next sleep to start, so a loop that sleeps again inside the span is woken again.
  ///
  /// - Parameter patience: real time to wait for that next sleep. A sleeper that does not sleep again, such as a single
  ///   timer, costs all of it. Code that needs longer than this to sleep again is counted short.
  public func advance(by duration: Duration, patience: Duration = .seconds(1)) async {
    let end = now.advanced(by: duration)
    while let (continuation, started) = wakeNext(until: end) {
      continuation.resume()
      _ = await reaches(started + 1, patience: patience)
    }
    state.withLock { $0.now = max($0.now, end) }
  }

  /// Takes the sleeper with the earliest deadline up to `end` and moves the time to it.
  private func wakeNext(until end: Instant) -> (CheckedContinuation<Void, any Error>, Int)? {
    state.withLock { state in
      let next = state.sleepers.min { ($0.value.deadline, $0.key) < ($1.value.deadline, $1.key) }
      guard let next, next.value.deadline <= end else { return nil }
      state.sleepers[next.key] = nil
      state.now = max(state.now, next.value.deadline)
      state.wakeups += 1
      return (next.value.continuation, state.started)
    }
  }

  private func reaches(_ count: Int, patience: Duration) async -> Bool {
    let id = newID()
    var deadline: Task<Void, Never>?
    let reached = await withCheckedContinuation { continuation in
      let isThere = state.withLock { state in
        if state.started >= count { return true }
        state.waiters[id] = Waiter(count: count, continuation: continuation)
        return false
      }
      if isThere { return continuation.resume(returning: true) }
      deadline = Task {
        try? await Task.sleep(for: patience)
        let waiter = state.withLock { $0.waiters.removeValue(forKey: id) }
        waiter?.continuation.resume(returning: false)
      }
    }
    deadline?.cancel()
    return reached
  }

  private func newID() -> Int {
    state.withLock { state in
      state.nextID += 1
      return state.nextID
    }
  }
}
