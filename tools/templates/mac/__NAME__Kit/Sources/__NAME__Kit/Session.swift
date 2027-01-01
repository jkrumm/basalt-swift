import Foundation

/// What the app comes back with after a restart: the open windows and the selection. The app target keeps each window's frame.
@MainActor
public final class Session {
  private enum Key {
    static let windows = "session.windows"
    static let selection = "session.selection"
  }

  private let defaults: UserDefaults
  /// While the app quits, a window that closes stays remembered.
  public var isFrozen = false

  public init(defaults: UserDefaults) {
    self.defaults = defaults
  }

  /// The windows to open. The first start opens the main window.
  public private(set) var openWindows: [AppWindow] {
    get {
      guard let names = defaults.stringArray(forKey: Key.windows) else { return [.main] }
      return names.compactMap(AppWindow.init)
    }
    set { defaults.set(newValue.map(\.rawValue), forKey: Key.windows) }
  }

  public func opened(_ window: AppWindow) {
    guard !isFrozen else { return }
    openWindows = openWindows.filter { $0 != window } + [window]
  }

  public func closed(_ window: AppWindow) {
    guard !isFrozen else { return }
    openWindows = openWindows.filter { $0 != window }
  }

  public var selection: Item.ID? {
    get { defaults.string(forKey: Key.selection).flatMap(UUID.init) }
    set { defaults.set(newValue?.uuidString, forKey: Key.selection) }
  }
}
