#if os(macOS)
  import AppKit

  /// Where the tooltip goes: centred under the control, above it when there is no room below, never outside the screen's visible frame.
  /// Screen coordinates: y grows upwards.
  enum MacTooltipPlacement {
    static let gap: CGFloat = 6
    static let margin: CGFloat = 8

    static func frame(anchor: CGRect, size: CGSize, visible: CGRect) -> CGRect {
      let x = min(max(anchor.midX - size.width / 2, visible.minX + margin), visible.maxX - size.width - margin)
      var y = anchor.minY - gap - size.height
      if y < visible.minY + margin { y = anchor.maxY + gap }
      y = min(y, visible.maxY - size.height - margin)
      return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }
  }

  // MARK: - When it shows

  /// The control a tooltip points at, in screen coordinates and the window it sits in.
  struct MacTooltipAnchor {
    var rect: CGRect
    weak var window: NSWindow?
    var textScale: CGFloat = 1
  }

  typealias MacTooltipCancel = @MainActor () -> Void

  /// What the coordinator needs from the screen: a clock, a timer, the panel and the input that closes it. The AppKit adapter is
  /// ``MacTooltipPanelStage``; the tests drive the coordinator through a fake one.
  @MainActor protocol MacTooltipStage: AnyObject {
    var now: Date { get }
    func schedule(after seconds: TimeInterval, _ work: @escaping @MainActor () -> Void) -> MacTooltipCancel
    /// Shows `tooltip` at `anchor`, or moves the tooltip that is already up. `fadingIn` is false when one was open a moment ago.
    func present(_ tooltip: MacTooltip, at anchor: MacTooltipAnchor, fadingIn: Bool)
    func remove()
    /// Calls `onInput` on a click, a scroll, a key or the app losing the front, until the returned closure runs.
    func watchInput(_ onInput: @escaping @MainActor () -> Void) -> MacTooltipCancel
  }

  /// The one authority on which tooltip is up: there is one pointer, so one tooltip across the window, the popover and the recording
  /// panel. A tooltip appears ``delay`` after the pointer rests on a control; while one is open, or one closed less than
  /// ``neighbourGrace`` ago, the next control's appears at once. A click, a scroll, a key or the app leaving the front closes it, and
  /// it does not come back until the pointer leaves and enters again. Keyboard focus shows it at once.
  @MainActor final class MacTooltipCoordinator {
    static let delay: TimeInterval = 0.4
    static let neighbourGrace: TimeInterval = 0.3
    static let shared = MacTooltipCoordinator(stage: MacTooltipPanelStage())

    /// One control's tooltip and where it is, read when the tooltip is about to show (a toolbar item can move).
    struct Target {
      let tooltip: MacTooltip
      let anchor: () -> MacTooltipAnchor?
    }

    private let stage: any MacTooltipStage
    private var pendingID: UUID?
    private var pendingTarget: Target?
    private var cancelPending: MacTooltipCancel?
    private var stopWatching: MacTooltipCancel?
    private var closedAt: Date?
    private(set) var shownID: UUID?

    init(stage: any MacTooltipStage) { self.stage = stage }

    /// The pointer entered (`inside`) or left the control `id`.
    func pointer(_ id: UUID, inside: Bool, target: Target) {
      if inside { arrive(id, target, instantly: false) } else { leave(id) }
    }

    /// The control `id` took or lost the keyboard focus.
    func focus(_ id: UUID, focused: Bool, target: Target) {
      if focused { arrive(id, target, instantly: true) } else { leave(id) }
    }

    /// The text of the control `id` changed while its tooltip is up or about to show.
    func refresh(_ id: UUID, target: Target) {
      if pendingID == id { pendingTarget = target }
      guard shownID == id, let anchor = target.anchor() else { return }
      stage.present(target.tooltip, at: anchor, fadingIn: false)
    }

    /// The control `id` is gone, or the pointer or focus left it.
    func leave(_ id: UUID) {
      if pendingID == id { clearPending() }
      if shownID == id {
        shownID = nil
        closedAt = stage.now
        stage.remove()
      }
      stopWatchingIfIdle()
    }

    /// A click, a scroll, a key: nothing is up and nothing is coming until a control is entered again.
    func dismiss() {
      clearPending()
      if shownID != nil {
        shownID = nil
        stage.remove()
      }
      closedAt = nil
      stopWatchingIfIdle()
    }

    private func arrive(_ id: UUID, _ target: Target, instantly: Bool) {
      guard shownID != id else { return }
      clearPending()
      if stopWatching == nil { stopWatching = stage.watchInput { [weak self] in self?.dismiss() } }
      let neighbour = shownID != nil || recentlyClosed
      if instantly || neighbour {
        show(id, target, fadingIn: !neighbour)
        return
      }
      pendingID = id
      pendingTarget = target
      cancelPending = stage.schedule(after: Self.delay) { [weak self] in
        guard let self, let latest = pendingTarget else { return }
        show(id, latest, fadingIn: true)
      }
    }

    private var recentlyClosed: Bool {
      guard let closedAt else { return false }
      return stage.now.timeIntervalSince(closedAt) < Self.neighbourGrace
    }

    private func show(_ id: UUID, _ target: Target, fadingIn: Bool) {
      clearPending()
      guard let anchor = target.anchor() else {
        stopWatchingIfIdle()
        return
      }
      shownID = id
      stage.present(target.tooltip, at: anchor, fadingIn: fadingIn)
    }

    private func clearPending() {
      cancelPending?()
      cancelPending = nil
      pendingID = nil
      pendingTarget = nil
    }

    private func stopWatchingIfIdle() {
      guard pendingID == nil, shownID == nil else { return }
      stopWatching?()
      stopWatching = nil
    }
  }
#endif
