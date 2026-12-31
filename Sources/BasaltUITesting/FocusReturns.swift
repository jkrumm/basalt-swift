#if os(macOS)
  import AppKit

  /// Checks that the keyboard focus is back where it was after something was opened over the view and closed again.
  ///
  /// Something must have the focus before opening. The focused control is compared by its kind, place and name, so a view
  /// that SwiftUI rebuilt in the same place counts as the same one.
  ///
  /// - Parameter patience: how long to wait for the focus to arrive, to move on opening and to come back.
  @MainActor
  public func focusReturns(
    in hosted: HostedView, patience: Duration = .seconds(3), open: () async throws -> Void,
    close: () async throws -> Void
  ) async throws {
    func focused() -> FocusedControl? { FocusedControl(in: hosted.window) }
    func wait(atMost limit: Duration, until done: () -> Bool) async throws {
      let clock = ContinuousClock()
      let deadline = clock.now + limit
      repeat {
        try await hosted.settle(for: .milliseconds(50))
      } while !done() && clock.now < deadline
    }

    try await wait(atMost: patience) { focused() != nil }
    guard let before = focused() else { throw HelperFailure("nothing had the keyboard focus before opening") }
    try await open()
    // What is opened may leave the focus where it is; then there is nothing to wait for but time.
    try await wait(atMost: min(patience, .seconds(1))) { focused() != before }
    try await close()
    try await wait(atMost: patience) { focused() == before }
    let after = focused()
    guard after == before else {
      throw HelperFailure("focus was on \(before), after closing it is on \(after?.description ?? "nothing")")
    }
  }

  private struct FocusedControl: Equatable, CustomStringConvertible {
    let kind: String
    let frame: NSRect
    let name: String

    var description: String {
      "\(kind)\(name.isEmpty ? "" : " \"\(name)\"") at \(Int(frame.minX)),\(Int(frame.minY))"
    }

    @MainActor
    init?(in window: NSWindow) {
      guard var view = window.firstResponder as? NSView else { return nil }
      // A focused text field hands the focus to the window's one field editor.
      if let editor = view as? NSText, editor.isFieldEditor, let field = editor.delegate as? NSView { view = field }
      kind = String(describing: type(of: view))
      frame = view.convert(view.bounds, to: nil)
      name =
        [
          view.accessibilityIdentifier(), view.accessibilityLabel() ?? "",
          (view as? NSTextField)?.placeholderString ?? "",
        ]
        .first { !$0.isEmpty } ?? ""
    }
  }
#endif
