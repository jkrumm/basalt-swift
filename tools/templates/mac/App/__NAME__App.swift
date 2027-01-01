import BasaltApp
import SwiftUI
import __NAME__Kit
import __NAME__UI

/// The menu bar item and the windows. Settings is a `Window`, because a menu bar app cannot reliably bring the
/// `Settings` scene to the front.
@main
struct __NAME__App: App {
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

  var body: some Scene {
    MenuBarExtra {
      PopoverView(model: delegate.model, open: delegate.open) { NSApplication.shared.terminate(nil) }
        .appRoot()
    } label: {
      MenuBarLabel(windows: delegate.windows)
    }
    .menuBarExtraStyle(.window)

    // Every window: AppKit's own restoration is off, since Session knows what was open.
    Window("__NAME__", id: AppWindow.main.rawValue) {
      MainView(model: delegate.model).remembered(.main, in: delegate.session).keepsFrame(of: .main).appRoot()
    }
    .defaultSize(width: 820, height: 540)
    .defaultLaunchBehavior(.suppressed)
    .restorationBehavior(.disabled)
    .commands {
      CommandGroup(replacing: .appSettings) {
        Button("Settings…") { delegate.open(.settings) }.keyboardShortcut(",")
      }
    }

    Window("__NAME__ Settings", id: AppWindow.settings.rawValue) {
      SettingsView().remembered(.settings, in: delegate.session).appRoot()
    }
    .windowResizability(.contentSize)
    .defaultLaunchBehavior(.suppressed)
    .restorationBehavior(.disabled)
    // __IF_GALLERY__

    Window("Gallery", id: AppWindow.gallery.rawValue) {
      GalleryView().remembered(.gallery, in: delegate.session).keepsFrame(of: .gallery).appRoot()
    }
    .defaultSize(width: 720, height: 560)
    .defaultLaunchBehavior(.suppressed)
    .restorationBehavior(.disabled)
    // __END__
  }
}

/// The menu bar item is there from the start, so it hands over `openWindow`.
private struct MenuBarLabel: View {
  let windows: WindowCoordinator
  @Environment(\.openWindow) private var openWindow

  var body: some View {
    Image(systemName: "square.stack")
      .accessibilityLabel("__NAME__")
      .onAppear { windows.install(openWindow) }
  }
}

extension View {
  /// Tells the session that this window is open, until the user closes it.
  fileprivate func remembered(_ window: AppWindow, in session: Session) -> some View {
    onAppear { session.opened(window) }.onDisappear { session.closed(window) }
  }

  /// Saves the window's size and place, and sets them again when it opens. SwiftUI does neither for a window whose
  /// restoration is off.
  fileprivate func keepsFrame(of window: AppWindow) -> some View {
    background(FrameKeeper(name: window.rawValue))
  }
}

private struct FrameKeeper: NSViewRepresentable {
  let name: String

  func makeNSView(context: Context) -> KeeperView {
    KeeperView(name: name)
  }

  func updateNSView(_ view: KeeperView, context: Context) {}

  final class KeeperView: NSView {
    private let name: String

    init(name: String) {
      self.name = name
      super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      guard let window else { return }
      // SwiftUI sets the default size after this call, so the saved frame waits for it.
      DispatchQueue.main.async { [name] in
        window.setFrameUsingName(name)
        window.setFrameAutosaveName(name)
      }
    }
  }
}
