#if os(macOS)
  import BasaltCore
  import ServiceManagement
  import SwiftUI

  /// "Launch at login" for a settings form: the switch, what macOS still waits for, and why a change failed. It shows what
  /// macOS reports, never what was clicked, and reads it again on appear and when the app becomes active, because the user
  /// can change it in System Settings.
  public struct LoginItemRow: View {
    @State private var model: LoginItemModel

    public init(_ item: any LoginItem = SMAppServiceLoginItem()) {
      _model = State(initialValue: LoginItemModel(item))
    }

    init(model: LoginItemModel) {
      _model = State(initialValue: model)
    }

    // Several views, not a stack: each becomes a row of the form it is in.
    public var body: some View {
      Toggle(
        String(localized: "Launch at login", bundle: #bundle, comment: "Switch: start the app when the user logs in"),
        isOn: Binding(get: { model.state.isOn }, set: { model.setEnabled($0) })
      )
      .onAppear { model.refresh() }
      .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
        model.refresh()
      }
      if let note = model.note {
        Text(note).macFont(.caption).foregroundStyle(Theme.Ink.muted)
        Button(
          String(localized: "Open Login Items…", bundle: #bundle, comment: "Opens that page of System Settings")
        ) {
          SMAppService.openSystemSettingsLoginItems()
        }
      }
      if let error = model.error {
        StatusLabel(.bad, error)
      }
    }
  }

  /// What the row shows, without the view.
  @MainActor
  @Observable
  final class LoginItemModel {
    private(set) var state = LoginItemState.notRegistered
    private(set) var error: String?
    private let item: any LoginItem

    /// Reads nothing yet: SwiftUI makes a view's initial state again on every update of its parent.
    init(_ item: any LoginItem) {
      self.item = item
    }

    var note: String? {
      guard state == .requiresApproval else { return nil }
      return String(
        localized: "Allow this app in System Settings > General > Login Items.", bundle: #bundle,
        comment: "Under the switch Launch at login, while macOS waits for the user's approval")
    }

    /// An error stays until the state has moved on.
    func refresh() {
      let now = item.state()
      guard now != state else { return }
      state = now
      error = nil
    }

    /// Always tries: the state before the click says nothing about whether macOS will accept it. It failed when macOS does
    /// not report what was asked for; a register that throws but leaves the item waiting for approval has its note.
    func setEnabled(_ enabled: Bool) {
      var reason: String?
      do {
        state = try item.setEnabled(enabled)
      } catch {
        reason = error.localizedDescription
        state = item.state()
      }
      guard state.isOn != enabled else {
        error = nil
        return
      }
      if let reason {
        error = String(
          localized: "Launch at login could not be changed: \(reason)", bundle: #bundle,
          comment: "The reason is a sentence from macOS")
      } else {
        error = String(
          localized: "macOS did not change the login item.", bundle: #bundle,
          comment: "Switching Launch at login had no effect, and macOS gave no reason")
      }
    }
  }
#endif
