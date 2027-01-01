import Foundation

// __IF_MAC__
/// What the app comes back with after a restart: the open windows and the selection. The app target keeps each window's frame.
// __IF_IOS__
/// What the app comes back with after a restart: the open item.
// __END__
@MainActor
public final class Session {
  private enum Key {
    // __IF_MAC__
    static let windows = "session.windows"
    // __END__
    static let selection = "session.selection"
  }

  private let defaults: UserDefaults
  // __IF_MAC__
  /// While the app quits, a window that closes stays remembered.
  public var isFrozen = false
  // __END__

  public init(defaults: UserDefaults) {
    self.defaults = defaults
  }

  // __IF_MAC__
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
  // __END__

  public var selection: Item.ID? {
    get { defaults.string(forKey: Key.selection).flatMap(UUID.init) }
    set { defaults.set(newValue?.uuidString, forKey: Key.selection) }
  }
}
