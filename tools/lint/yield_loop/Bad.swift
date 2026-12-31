func wait(for done: () -> Bool) async {
  while !done() {
    await Task.yield()
  }
}
