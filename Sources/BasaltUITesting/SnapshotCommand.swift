#if os(macOS)
  import AppKit

  /// The `--ui-snapshot <dir>` flag of an app's snapshot build.
  @MainActor
  public enum SnapshotCommand {
    static let flag = "--ui-snapshot"

    /// Call it first in `main()`. With the flag it runs `draw` without a Dock icon or the focus and ends the process: 0 when
    /// `draw` returns no failures, else 1. Without the flag it returns false and the app starts.
    public static func run(
      arguments: [String] = CommandLine.arguments, _ draw: @escaping @MainActor (URL) async -> Int
    ) -> Bool {
      guard arguments.contains(flag) else { return false }
      guard let directory = directory(in: arguments) else {
        print("\(flag) needs a folder: \(flag) <dir>")
        exit(1)
      }
      let application = NSApplication.shared
      application.setActivationPolicy(.accessory)
      Task { exit(await draw(directory) == 0 ? 0 : 1) }
      application.run()
      return true
    }

    static func directory(in arguments: [String]) -> URL? {
      guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
      let path = arguments[index + 1]
      return path.isEmpty || path.hasPrefix("--") ? nil : URL(filePath: path, directoryHint: .isDirectory)
    }
  }
#endif
