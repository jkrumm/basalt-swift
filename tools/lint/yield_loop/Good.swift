func wait(for done: () -> Bool) async throws {
  while !done() {
    try await Task.sleep(for: .milliseconds(10))
  }
}
