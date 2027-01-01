import BasaltUITesting
import Observation
import Testing

/// Asks every ten seconds, whether or not anything happened.
@MainActor
private func poll(on clock: ManualClock) -> Task<Void, Never> {
  Task {
    while (try? await clock.sleep(for: .seconds(10))) != nil {}
  }
}

/// Waits for an event and never for time.
@MainActor
private func listen(to events: AsyncStream<Void>) -> Task<Void, Never> {
  Task {
    for await _ in events {}
  }
}

private struct Row {
  let title: String
}

@MainActor
@Observable
private final class Model {
  var title = ""
  var rows: [Row] = []

  /// One write where the value is ready.
  func load() {
    title = "Inbox"
  }

  /// Shows a placeholder first: two writes where one is enough.
  func loadTwice() {
    title = "Loading"
    title = "Inbox"
  }

  /// Writes the rows it already has.
  func refreshRows() {
    rows = rows.map { $0 }
  }

  /// Writes the title it already has.
  func refreshTitle() {
    let same = title
    title = same
  }
}

@Suite("Ledger: wakeups and redraws are counted")
@MainActor
struct LedgerTests {
  @Test("An idle hour of a 10 s poll counts 360 wakeups")
  func polling() async throws {
    let clock = ManualClock()
    let task = poll(on: clock)
    defer { task.cancel() }
    try await clock.started(1)
    await clock.advance(by: .seconds(3600))
    #expect(clock.wakeups == 360)
  }

  @Test("An idle hour of an event-driven model counts none")
  func eventDriven() async {
    let clock = ManualClock()
    let (events, end) = AsyncStream.makeStream(of: Void.self)
    let task = listen(to: events)
    await clock.advance(by: .seconds(3600))
    #expect(clock.wakeups == 0)
    end.finish()
    await task.value
  }

  @Test("A cancelled sleep counts nothing")
  func cancelled() async throws {
    let clock = ManualClock()
    let task = poll(on: clock)
    try await clock.started(1)
    task.cancel()
    await task.value
    await clock.advance(by: .seconds(3600))
    #expect(clock.wakeups == 0)
  }

  @Test("Sleepers wake in the order of their deadlines, each at its own time")
  func order() async throws {
    let clock = ManualClock()
    var woken: [Int] = []
    let tasks = [30, 10, 20].map { seconds in
      Task {
        try await clock.sleep(for: .seconds(seconds))
        woken.append(seconds)
        #expect(clock.now.offset == .seconds(seconds))
        // Sleeps again, so advancing does not wait out its patience.
        try await clock.sleep(for: .seconds(3600))
      }
    }
    defer {
      for task in tasks { task.cancel() }
    }
    try await clock.started(3)
    await clock.advance(by: .seconds(30))
    #expect(woken == [10, 20, 30])
    #expect(clock.now.offset == .seconds(30))
  }

  @Test("Waiting for a sleep that never starts fails")
  func neverSleeps() async {
    let error = await #expect(throws: HelperFailure.self) {
      try await ManualClock().started(1, patience: .zero)
    }
    #expect(error?.description == "0 sleeps started, waited for 1")
  }

  @Test("One write counts 1, a planted second one 2")
  func doubleWrite() async {
    let good = Model()
    #expect(await changes(of: { good.title }, during: { good.load() }) == 1)
    let planted = Model()
    #expect(await changes(of: { planted.title }, during: { planted.loadTwice() }) == 2)
  }

  @Test("An equal value counts where Observation reports it, and only there")
  func equalValue() async {
    let model = Model()
    model.rows = [Row(title: "a")]
    #expect(await changes(of: { model.rows }, during: { model.refreshRows() }) == 1)
    #expect(await changes(of: { model.title }, during: { model.refreshTitle() }) == 0)
  }

  @Test("A write after the closure is not counted")
  func stops() async {
    let model = Model()
    let count = await changes(of: { model.title }, during: {})
    model.load()
    #expect(count == 0)
  }
}
