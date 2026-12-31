import BasaltUITesting
import Testing

private final class Model {
  var onEvent: (() -> Void)?
  let name = "model"
}

@MainActor
struct VisitsDoNotGrowTests {
  @Test("Visits that release their model pass")
  func released() async throws {
    try await visitsDoNotGrow {
      let model = Model()
      model.onEvent = { [weak model] in _ = model?.name }
      return model
    }
  }

  @Test("A model that holds itself is caught")
  func retainCycle() async {
    let error = await #expect(throws: HelperFailure.self) {
      try await visitsDoNotGrow(patience: .milliseconds(200)) {
        let model = Model()
        model.onEvent = { _ = model.name }
        return model
      }
    }
    #expect(error?.description == "20 of 20 visits left their model alive")
  }
}
