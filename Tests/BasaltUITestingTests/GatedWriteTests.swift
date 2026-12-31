import BasaltApp
import BasaltUITesting
import Testing

/// The saver as an app writes it too quickly: a task per edit, and a failure that puts the old value back.
@MainActor
private final class NaiveSaver {
  var value = 0
  private let write: (Int) async throws -> Void

  init(_ write: @escaping (Int) async throws -> Void) {
    self.write = write
  }

  func set(_ new: Int) {
    let old = value
    value = new
    Task {
      do { try await write(new) } catch { value = old }
    }
  }
}

@MainActor
struct GatedWriteTests {
  @Test("A saver that runs one write at a time ends on the second edit")
  func serialSaverWins() async throws {
    let gate = GatedWrite<Int>()
    let saver = LatestWrite(0) { try await gate.write($0) }
    try await gate.secondEditWins(1, then: 2, set: { saver.set($0) }, shown: { saver.value })
  }

  @Test("A saver that runs both writes at once is caught")
  func naiveSaverLoses() async {
    let gate = GatedWrite<Int>()
    let saver = NaiveSaver { try await gate.write($0) }
    await #expect(throws: HelperFailure.self) {
      try await gate.secondEditWins(1, then: 2, set: { saver.set($0) }, shown: { saver.value }, patience: .seconds(1))
    }
    #expect(gate.stored == 1)
  }

  @Test("A saver that holds on to the refused input passes")
  func refusedInputIsKept() async throws {
    let gate = GatedWrite<Int>()
    let saver = LatestWrite(0) { try await gate.write($0) }
    try await gate.failedEditKeepsInput(1, then: 2, set: { saver.set($0) }, kept: { saver.failure?.refused })
  }

  @Test("A saver that drops the input on a failure is caught")
  func droppedInputIsCaught() async {
    let gate = GatedWrite<Int>()
    let saver = NaiveSaver { try await gate.write($0) }
    await #expect(throws: HelperFailure.self) {
      try await gate.failedEditKeepsInput(
        1, then: 2, set: { saver.set($0) }, kept: { saver.value }, patience: .seconds(1))
    }
  }
}
