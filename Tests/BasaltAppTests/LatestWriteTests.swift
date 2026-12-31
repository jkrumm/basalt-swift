import Testing

@testable import BasaltApp
import BasaltUITesting

@MainActor
struct LatestWriteTests {
  private struct Refused: Error {}

  @Test("Three quick edits give two writes, one at a time, and end on the third")
  func quickEdits() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.set(1)
    #expect(holder.value == 1)
    #expect(holder.stored == 0)
    #expect(holder.isSaving)
    await gate.arrival(1)
    holder.set(2)
    holder.set(3)
    #expect(holder.value == 3)
    #expect(gate.values == [1])
    gate.finish()
    await gate.arrival(2)
    #expect(holder.stored == 1)
    #expect(holder.value == 3)
    gate.finish()
    await holder.flush()
    #expect(gate.values == [1, 3])
    #expect(gate.mostAtOnce == 1)
    #expect(holder.value == 3)
    #expect(holder.stored == 3)
    #expect(!holder.isSaving)
  }

  @Test("A failure returns to the stored value and keeps the input, and retry saves it")
  func failureAndRetry() async {
    let gate = HeldWrite<String>()
    let holder = LatestWrite("old") { try await gate.write($0) }
    holder.set("typed")
    await gate.arrival(1)
    gate.finish(throwing: Refused())
    await holder.flush()
    #expect(holder.value == "old")
    #expect(holder.stored == "old")
    #expect(holder.failure?.refused == "typed")
    #expect(holder.failure?.error is Refused)
    #expect(!holder.isSaving)

    holder.retry()
    #expect(holder.value == "typed")
    #expect(holder.failure == nil)
    await gate.arrival(2)
    gate.finish()
    await holder.flush()
    #expect(gate.values == ["typed", "typed"])
    #expect(holder.stored == "typed")
    #expect(holder.failure == nil)
  }

  @Test("An older failure stays silent while a newer value waits, and the newer one decides")
  func olderFailure() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.set(1)
    await gate.arrival(1)
    holder.set(2)
    gate.finish(throwing: Refused())
    await gate.arrival(2)
    #expect(holder.failure == nil)
    #expect(holder.value == 2)
    gate.finish()
    await holder.flush()
    #expect(holder.failure == nil)
    #expect(holder.stored == 2)
  }

  @Test("After a failed write the old value is written again, since the failed one may have arrived")
  func backAfterFailure() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.set(1)
    await gate.arrival(1)
    holder.set(0)
    gate.finish(throwing: Refused())
    await gate.arrival(2)
    gate.finish()
    await holder.flush()
    #expect(gate.values == [1, 0])
    #expect(holder.stored == 0)
  }

  @Test("A value that is already stored is not written")
  func unchanged() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.set(0)
    #expect(!holder.isSaving)
    holder.set(1)
    await gate.arrival(1)
    holder.set(2)
    holder.set(1)
    gate.finish()
    await holder.flush()
    #expect(gate.values == [1])
    #expect(holder.stored == 1)
  }

  @Test("A refresh is taken at rest and ignored while a write runs")
  func lateRefresh() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.refresh(5)
    #expect(holder.value == 5)
    #expect(holder.stored == 5)
    holder.set(6)
    await gate.arrival(1)
    holder.refresh(5)
    #expect(holder.value == 6)
    gate.finish()
    await holder.flush()
    #expect(holder.value == 6)
    #expect(holder.stored == 6)
  }

  @Test("A read that began before an edit does not win, even when it ends after the save")
  func lateRead() async {
    let holder = LatestWrite(0) { _ in }
    await holder.refresh {
      await holder.set(1)
      await holder.flush()
      return 0
    }
    #expect(holder.value == 1)
    #expect(holder.stored == 1)
    await holder.refresh { 7 }
    #expect(holder.value == 7)
  }

  @Test("A refresh that finds the refused input stored clears the failure, another one keeps it")
  func refreshAfterFailure() async {
    let gate = HeldWrite<Int>()
    let holder = LatestWrite(0) { try await gate.write($0) }
    holder.set(1)
    await gate.arrival(1)
    gate.finish(throwing: Refused())
    await holder.flush()
    holder.refresh(4)
    #expect(holder.value == 4)
    #expect(holder.failure?.refused == 1)
    holder.refresh(1)
    #expect(holder.failure == nil)
  }

  @Test("The quiet time starts again with each edit, and one write follows")
  func quietTime() async throws {
    let gate = HeldWrite<Int>()
    let clock = ManualClock()
    let holder = LatestWrite(0, quietTime: .seconds(1), clock: clock) { try await gate.write($0) }
    holder.set(1)
    try await clock.started(1)
    await clock.advance(by: .milliseconds(900), patience: .zero)
    holder.set(2)
    try await clock.started(2)
    await clock.advance(by: .milliseconds(900), patience: .zero)
    #expect(clock.wakeups == 0)
    #expect(gate.values.isEmpty)
    await clock.advance(by: .milliseconds(100), patience: .zero)
    await gate.arrival(1)
    gate.finish()
    await holder.flush()
    #expect(gate.values == [2])
    #expect(holder.stored == 2)
  }

  @Test("Flush skips the quiet time and waits for the running and the waiting write")
  func flush() async throws {
    let gate = HeldWrite<Int>()
    let clock = ManualClock()
    let holder = LatestWrite(0, quietTime: .seconds(1), clock: clock) { try await gate.write($0) }
    holder.set(1)
    try await clock.started(1)
    var flushed = false
    let flush = Task {
      await holder.flush()
      flushed = true
    }
    await gate.arrival(1)
    holder.set(2)
    gate.finish()
    await gate.arrival(2)
    #expect(!flushed)
    gate.finish()
    await flush.value
    #expect(flushed)
    #expect(gate.values == [1, 2])
    #expect(holder.stored == 2)
    #expect(!holder.isSaving)
  }

  @Test("A released holder still writes the last value, and then goes")
  func released() async {
    let gate = HeldWrite<Int>()
    let (isGone, end) = AsyncStream.makeStream(of: Never.self)
    var holder: LatestWrite<Int>? = holding(ReleaseSignal(end), gate)
    holder?.set(1)
    await gate.arrival(1)
    holder?.set(2)
    // The capture list takes the object now; a `weak var` is a warning on a newer compiler, `weak let` too new for CI's.
    let isReleased = { [weak holder] in holder == nil }
    holder = nil
    gate.finish()
    await gate.arrival(2)
    #expect(gate.values == [1, 2])
    gate.finish()
    for await _ in isGone {}
    #expect(isReleased())
  }

  /// A holder whose release ends the signal's stream.
  private func holding(_ signal: ReleaseSignal, _ gate: HeldWrite<Int>) -> LatestWrite<Int> {
    LatestWrite(0) { [signal] value in
      _ = signal
      try await gate.write(value)
    }
  }
}
