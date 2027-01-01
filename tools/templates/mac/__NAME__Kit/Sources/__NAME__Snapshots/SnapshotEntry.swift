import BasaltUITesting
import Foundation
import __NAME__Kit

/// `make snapshots`: draws every picture and exits 1 when one failed.
@main
enum SnapshotEntry {
  static func main() {
    let isSnapshotRun = SnapshotCommand.run { directory in
      await SnapshotVariants(AppWindow.allCases.flatMap(Pictures.of)).write(to: directory)
    }
    if !isSnapshotRun {
      print("usage: __NAME__Snapshots --ui-snapshot <dir>")
      exit(2)
    }
  }
}
