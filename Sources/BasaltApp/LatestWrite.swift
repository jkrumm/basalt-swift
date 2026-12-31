import Observation

/// One value that is shown at once and saved behind the view, such as a stepper's or a switch's.
///
/// One write runs at a time, and what is set meanwhile collapses to the newest value, which is written next. So quick
/// edits end on the newest one. A running write is never cancelled: it may already have arrived.
///
/// When a save fails, the view goes back to what is stored and ``failure`` keeps the refused input. A holder that is
/// released still finishes what it has accepted.
@MainActor
@Observable
public final class LatestWrite<Value: Sendable & Equatable> {
  /// A save that failed, with the input it was for.
  public struct Failure: Sendable {
    public let error: any Error
    public let refused: Value
  }

  /// What the view shows.
  public private(set) var value: Value
  /// What was last confirmed, by a write or a refresh.
  public private(set) var stored: Value
  /// A write runs or waits.
  public private(set) var isSaving = false
  /// Set when the newest write failed, until the next edit, a retry or a refresh that finds the refused input stored.
  public private(set) var failure: Failure?

  @ObservationIgnored private let write: @Sendable (Value) async throws -> Void
  @ObservationIgnored private let quietTime: Duration?
  @ObservationIgnored private let clock: any Clock<Duration>

  /// The newest value no write has taken yet.
  @ObservationIgnored private var waiting: Value?
  @ObservationIgnored private var run: Task<Void, Never>?
  @ObservationIgnored private var quiet: Task<Void, Never>?
  @ObservationIgnored private var flushes = 0
  @ObservationIgnored private var edits = 0
  /// A write started and was not confirmed: it may have arrived all the same, so `stored` is not certain.
  @ObservationIgnored private var isUncertain = false

  /// - Parameters:
  ///   - stored: the value as it is stored now.
  ///   - quietTime: how long no edit may come before a write starts. `nil` writes at once.
  ///   - write: saves one value, and returns only once it is stored.
  public init(
    _ stored: Value, quietTime: Duration? = nil, clock: any Clock<Duration> = ContinuousClock(),
    write: @escaping @Sendable (Value) async throws -> Void
  ) {
    value = stored
    self.stored = stored
    self.quietTime = quietTime
    self.clock = clock
    self.write = write
  }

  /// Shows the value at once and saves it.
  public func set(_ newValue: Value) {
    edits += 1
    value = newValue
    failure = nil
    if !isSaving && isStored(newValue) { return }
    waiting = newValue
    startQuietTime()
    guard run == nil else { return }
    isSaving = true
    // Holds self until the last accepted value is written.
    run = Task { await self.writeWaiting() }
  }

  /// Saves the refused input again.
  public func retry() {
    guard let failure else { return }
    set(failure.refused)
  }

  /// Takes a value read from outside. Ignored while a write runs or waits.
  ///
  /// When reading takes time, use ``refresh(reading:)``: only that one knows of an edit saved since the read began.
  public func refresh(_ outside: Value) {
    guard !isSaving else { return }
    value = outside
    stored = outside
    isUncertain = false
    if failure?.refused == outside { failure = nil }
  }

  /// Reads the value from outside and takes it, unless an edit came before the read ended. Reads nothing while a write
  /// runs or waits.
  public func refresh(reading read: @Sendable () async throws -> Value) async rethrows {
    guard !isSaving else { return }
    let editsBefore = edits
    let outside = try await read()
    guard edits == editsBefore else { return }
    refresh(outside)
  }

  /// Writes what waits without the quiet time and returns when nothing is pending, for a window that closes or an app
  /// that quits. A save that fails ends it too: see ``failure``.
  public func flush() async {
    flushes += 1
    defer { flushes -= 1 }
    endQuietTime()
    while let run { await run.value }
  }

  private func isStored(_ candidate: Value) -> Bool {
    !isUncertain && candidate == stored
  }

  private func writeWaiting() async {
    while waiting != nil {
      // An edit during the wait puts a new quiet time in place of the old one.
      while let quiet {
        await quiet.value
        if self.quiet == quiet { self.quiet = nil }
      }
      guard let next = waiting else { break }
      waiting = nil
      if isStored(next) { continue }
      isUncertain = true
      do {
        try await write(next)
        stored = next
        isUncertain = false
      } catch {
        // With a newer value waiting, that one decides.
        if waiting == nil {
          value = stored
          failure = Failure(error: error, refused: next)
        }
      }
    }
    run = nil
    isSaving = false
  }

  private func startQuietTime() {
    endQuietTime()
    guard let quietTime, flushes == 0 else { return }
    quiet = Task { [clock] in
      // Throws only when a newer edit or a flush cancels it, and both are handled by who waits for it.
      try? await clock.sleep(for: quietTime)
    }
  }

  private func endQuietTime() {
    quiet?.cancel()
    quiet = nil
  }
}
