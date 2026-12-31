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

/// A write that ends only when the test says so.
@MainActor
final class GatedWrite<Value: Sendable> {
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

/// A clock that moves only when the test says so.
final class TestClock: Clock {
  struct Instant: InstantProtocol {
    var offset = Duration.zero
    func advanced(by duration: Duration) -> Instant { Instant(offset: offset + duration) }
    func duration(to other: Instant) -> Duration { other.offset - offset }
    static func < (left: Instant, right: Instant) -> Bool { left.offset < right.offset }
  }

  private struct State {
    var now = Instant()
    var nextID = 0
    var sleeping: [Int: (deadline: Instant, continuation: CheckedContinuation<Void, any Error>)] = [:]
  }

  private let state = Mutex(State())
  private let arrivals = Arrivals()

  var now: Instant { state.withLock { $0.now } }
  var minimumResolution: Duration { .zero }
  var isSleeping: Bool { state.withLock { !$0.sleeping.isEmpty } }

  func sleep(until deadline: Instant, tolerance: Duration?) async throws {
    let id = state.withLock { state in
      state.nextID += 1
      return state.nextID
    }
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
        let isCancelled = state.withLock { state in
          if Task.isCancelled { return true }
          state.sleeping[id] = (deadline, continuation)
          return false
        }
        if isCancelled { continuation.resume(throwing: CancellationError()) }
        arrivals.add()
      }
    } onCancel: {
      let sleeper = state.withLock { $0.sleeping.removeValue(forKey: id) }
      sleeper?.continuation.resume(throwing: CancellationError())
    }
  }

  /// Returns once this many sleeps have started, ended ones included.
  func sleepers(_ count: Int) async {
    await arrivals.wait(for: count)
  }

  func advance(by duration: Duration) {
    let due = state.withLock { state in
      state.now = state.now.advanced(by: duration)
      let now = state.now
      let due = state.sleeping.filter { $0.value.deadline <= now }
      for id in due.keys { state.sleeping[id] = nil }
      return due.values.map(\.continuation)
    }
    for continuation in due { continuation.resume() }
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
