/// Opens and closes a screen again and again and checks that no visit's model is still alive: the growth that only shows
/// after many visits.
///
/// - Parameter visit: opens the screen, closes it and returns its model. It must keep no reference of its own.
@MainActor
public func visitsDoNotGrow<Model: AnyObject>(
  times: Int = 20, patience: Duration = .seconds(5), visit: () async throws -> Model
) async throws {
  var models: [() -> Model?] = []
  for _ in 0..<times {
    let model = try await visit()
    models.append { [weak model] in model }
  }
  // A task that still holds a model ends on its own time.
  let clock = ContinuousClock()
  let deadline = clock.now + patience
  var alive = models.count { $0() != nil }
  while alive > 0, clock.now < deadline {
    try await Task.sleep(for: .milliseconds(50))
    alive = models.count { $0() != nil }
  }
  guard alive == 0 else { throw HelperFailure("\(alive) of \(times) visits left their model alive") }
}
