#if os(macOS)
  import ServiceManagement

  /// What macOS says about the app's login item.
  public enum LoginItemState: Sendable {
    case enabled
    /// Registered, but macOS starts the app only once the user allows it in System Settings.
    case requiresApproval
    case notRegistered
    /// What macOS answers for an app that never registered; not a failure.
    case notFound

    /// Waiting for approval counts as on: the app is registered, and switching off unregisters it.
    public var isOn: Bool {
      switch self {
      case .enabled, .requiresApproval: true
      case .notRegistered, .notFound: false
      }
    }
  }

  /// The app's login item, behind a port so a test, a preview or a snapshot build never registers the app.
  @MainActor
  public protocol LoginItem {
    func state() -> LoginItemState
    /// Registers or unregisters the app and returns what macOS says afterwards, which may differ from what was asked.
    func setEnabled(_ enabled: Bool) throws -> LoginItemState
  }

  /// The real login item, through `SMAppService.mainApp`: the registration belongs to the bundle that is running.
  public struct SMAppServiceLoginItem: LoginItem {
    public init() {}

    public func state() -> LoginItemState {
      Self.map(SMAppService.mainApp.status)
    }

    public func setEnabled(_ enabled: Bool) throws -> LoginItemState {
      let service = SMAppService.mainApp
      if enabled {
        if service.status != .enabled { try service.register() }
      } else if state().isOn {
        try service.unregister()
      }
      return state()
    }

    static func map(_ status: SMAppService.Status) -> LoginItemState {
      switch status {
      case .enabled: .enabled
      case .requiresApproval: .requiresApproval
      case .notRegistered: .notRegistered
      case .notFound: .notFound
      @unknown default: .notFound
      }
    }
  }

  /// A login item that touches nothing, for tests, previews and snapshot builds.
  public final class InMemoryLoginItem: LoginItem {
    private var current: LoginItemState
    private let registered: LoginItemState
    private let failure: (any Error)?

    /// - Parameters:
    ///   - state: what it reads as before the first change.
    ///   - registered: what it reads as once switched on.
    ///   - failure: thrown by every change, which then changes nothing.
    public init(
      _ state: LoginItemState = .notFound, registered: LoginItemState = .enabled, failure: (any Error)? = nil
    ) {
      current = state
      self.registered = registered
      self.failure = failure
    }

    public func state() -> LoginItemState { current }

    public func setEnabled(_ enabled: Bool) throws -> LoginItemState {
      if let failure { throw failure }
      current = enabled ? registered : .notRegistered
      return current
    }
  }
#endif
