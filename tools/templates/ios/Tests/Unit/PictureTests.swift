import BasaltUITesting
import Foundation
import Testing

/// Runs inside the app, which gives the pictures a real window.
@MainActor
struct PictureTests {
  @Test("Every view is drawn: light, dark, at the smallest width and with large text")
  func pictures() async throws {
    let folder = ProcessInfo.processInfo.environment["SNAPSHOTS"]
    let directory = folder.map { URL(filePath: $0) } ?? .temporaryDirectory.appending(path: "snapshots")
    let failures = await SnapshotVariants(Pictures.all).write(to: directory)
    #expect(failures == 0, "the lines with FAILED name the pictures and why")
  }
}
