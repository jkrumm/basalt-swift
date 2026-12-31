import Synchronization

/// Counts events, and lets a test wait for the nth one.
final class Arrivals: Sendable {
  private struct State {
    var count = 0
    var waiters: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []
  }

  private let state = Mutex(State())

  func add() {
    let due = state.withLock { state in
      state.count += 1
      let count = state.count
      let due = state.waiters.filter { $0.count <= count }.map(\.continuation)
      state.waiters.removeAll { $0.count <= count }
      return due
    }
    for continuation in due { continuation.resume() }
  }

  func wait(for count: Int) async {
    await withCheckedContinuation { continuation in
      let isDue = state.withLock { state in
        if state.count >= count { return true }
        state.waiters.append((count, continuation))
        return false
      }
      if isDue { continuation.resume() }
    }
  }
}

/// A write that ends only when the test says so, one at a time and in the order of the test. `BasaltUITesting.GatedWrite`
/// releases them itself and judges the outcome, so it cannot stop a test between two writes.
@MainActor
final class HeldWrite<Value: Sendable> {
  private(set) var values: [Value] = []
  private(set) var mostAtOnce = 0
  private var running: [CheckedContinuation<Void, any Error>] = []
  private let arrivals = Arrivals()

  func write(_ value: Value) async throws {
    try await withCheckedThrowingContinuation { continuation in
      values.append(value)
      running.append(continuation)
      mostAtOnce = max(mostAtOnce, running.count)
      arrivals.add()
    }
  }

  /// Returns once this many writes have started.
  func arrival(_ count: Int) async {
    await arrivals.wait(for: count)
  }

  /// Ends the oldest running write.
  func finish(throwing error: (any Error)? = nil) {
    let continuation = running.removeFirst()
    if let error { continuation.resume(throwing: error) } else { continuation.resume() }
  }
}

/// Ends its stream when it is released.
final class ReleaseSignal: Sendable {
  private let end: AsyncStream<Never>.Continuation

  init(_ end: AsyncStream<Never>.Continuation) {
    self.end = end
  }

  deinit { end.finish() }
}
