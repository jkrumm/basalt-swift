# basalt-swift

basalt-swift is one Swift package that gives an iPhone or Mac app the basalt look: import `BasaltUI` and take colours, type sizes, spacing and glass from `Theme`. It is generated from the tokens of [basalt-ui](https://github.com/jkrumm/basalt-ui) and built on Apple's own controls. It holds the theme, a set of components, a text view for documents, a sandboxed web island and charts.

For your agent: add basalt-swift, `import BasaltUI`, style with `Theme`.

## Install

Needs Swift 6.2, macOS 15 or iOS 26. Releases are tagged; pin the commit (revision) of the one you want.

```swift
dependencies: [
  .package(url: "https://github.com/jkrumm/basalt-swift", revision: "<commit>")
],
targets: [
  .target(name: "App", dependencies: [.product(name: "BasaltUI", package: "basalt-swift")])
]
```

### A small app: BasaltCore

An app that needs only the theme, the two status views and the Mac tooltip can link the smaller `BasaltCore` product and `import BasaltCore` for `Theme`, `StatusLabel`, `NoticeStrip` and `macTooltip`, without the other components, web island or chart page. A release build with one empty window and `Theme`, `StatusLabel` and `NoticeStrip` grew by 488 KB with `BasaltCore` and 2.3 MB with `BasaltUI` (macOS, Swift 6.4, `du -sk`). `BasaltUI` includes all of `BasaltCore`, so apps importing it see no change. `BasaltApp` depends on `BasaltCore` alone, so an app that links the two gets neither `BasaltUI` nor its chart page. It does not bring `BasaltUI` along: an app that imports it names that product itself.

### Long text: BasaltDocument

Link the `BasaltDocument` product and `import BasaltDocument` if your app needs only `DocumentText` and should stay small. It brings no other components, web island or chart page. It depends on `BasaltCore`, so for `Theme` or the status views, name and import `BasaltCore` too. `BasaltUI` includes `BasaltDocument`, so apps that import `BasaltUI` see no change.

## Use

Colours follow the appearance they are drawn in: light, dark, and both with increased contrast. `themeGlass` and `themeGlassButton` draw the system glass on macOS 26 and iOS 26; macOS 15 gets a flat panel with a hairline.

```swift
import BasaltUI
import SwiftUI

struct SyncCard: View {
  let sync: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
      Text("Last sync").themeFont(.footnote).foregroundStyle(Theme.Ink.muted)
      Text("Two minutes ago").themeFont(.body)
      Button("Sync now", action: sync).themeGlassButton()
    }
    .padding(Theme.Spacing.lg)
    .background(Theme.Surface.panel, in: .rect(cornerRadius: Theme.Radius.card))
  }
}
```

## Status

basalt-swift has two status components that follow the platform. `StatusLabel` shows a status with its symbol; `NoticeStrip` runs across the full width, with actions and an optional Dismiss button. Kinds: `bad`, `warn`, `good`, `neutral`. Empty text draws nothing.

```swift
StatusLabel(.warn, "Last sync failed")

NoticeStrip(.bad, "The server is not reachable", dismiss: { hidden = true }) {
  Button("Retry", action: retry)
}
```

`.environment(\.basaltDensity, .touch)` overrides the platform's density. On a Mac, `.environment(\.macTextScale, 1.25)` makes the text of `macFont` and `themeFont` larger, for an app that offers its own text sizes. `Theme.Motion.selection` with `basaltAnimation(_:value:)`, or with `withBasaltAnimation` for a change made by an action, stands still under Reduce Motion. Both take nil while a scene has to stand still.

## Tooltips on the Mac

`.macTooltip` gives a Mac app's icon button a tooltip that says what it does: a title, one sentence, the key as a keycap and, while the control is disabled, the reason. It is in the `BasaltCore` product, Mac only. Use it instead of `.help`, never both; the same text is the accessibility hint. Put it after `.disabled`, so a disabled control still says why. It appears after 0.4 s, or at once on keyboard focus, and closes on click, scroll or key.

```swift
Button("New memo", systemImage: "square.and.pencil", action: create)
  .labelStyle(.iconOnly)
  .macTooltip(MacTooltip("New memo", "Opens an empty memo", shortcut: "⌘N"))
```

## Components

BasaltUI ships ready-made components that follow the platform's density, with smaller type and controls on the Mac than on iPhone, and no animation under Reduce Motion.

- **Controls**
  - `.buttonStyle(.primary)`: the one filled button
  - `FilterChip`: capsule toggle
  - `CopyButton`: glass button that confirms the copy
  - `ComposerField`: unframed multi-line text input
- **Containers**
  - `.detailCard()`, with `DetailSectionLabel`
  - `ChipFlowLayout`: wraps chips
  - `.floatingBarBackdrop(edge:)`: solid backing for a bar over scrolling content
  - `ToastBanner`: result of an action, optional Undo
- **Content**
  - `LabelChip`: kind of an item
  - `StatTile`: headline number
  - `ElapsedTimerText`: running time, in the body role unless you set a font
- **Screens**
  - `WhatsNewView`, `WhatsNewHistoryView`: release notes your app passes in
  - `ZoomableImageView`: pinch, drag, double-tap, share

## Documents

`DocumentText` shows long text in one system text view, so a reader can select and copy across all paragraphs. It takes `heading`, `body`, `caption` or `code` blocks, each an `AttributedString`, and draws parsed inline markdown (bold, italic, code, strikethrough, links) without parsing markdown itself. It is as tall as its text inside your `ScrollView`, or scrolls itself with `scrolls: true`. `allows:` sets which links work (default `http`, `https`, `mailto`): refused ones show as plain text, followed ones go to `openURL`. `textScale` (0.8 to 2) multiplies the density's size, and iPhone text follows Dynamic Type. On a Mac, Cmd-F searches the focused text in the system find bar, at the top of the scroll view around it, yours or its own; `takesCommandF: false` leaves the key to your app, whose menu opens the find with a `DocumentFind` passed as `find:`. iPhone uses system find. `label:` names the text for a screen reader.

```swift
ScrollView {
  DocumentText([
    DocumentBlock(.heading, verbatim: message.title),
    DocumentBlock(.caption, verbatim: message.time),
    DocumentBlock(.body, message.text), // an AttributedString, for example of parsed markdown
  ])
  .padding(Theme.Spacing.lg)
}
```

## App parts

BasaltApp, a second product, holds what menu-bar and Mac apps otherwise rewrite around their views.

- **`LoginItemRow`** (Mac only): a "Launch at login" settings switch. It shows what macOS reports, when the user must allow the app in System Settings, and why a change failed. Use `InMemoryLoginItem()` in tests and previews to register nothing.
- **`WindowCoordinator`** (Mac only): `open(id:)` opens a SwiftUI window in front, even before SwiftUI hands over `openWindow`. The Dock icon shows while a real window is open or minimised, and goes when the last closes.
- **`KeychainItem`** (Mac and iPhone): saves, reads and deletes one secret text. `read()` returns `nil` only when nothing is saved and throws otherwise, for example when the Keychain is locked.
- **`LatestWrite`** (Mac and iPhone): saves one value that a view edits. `set(_:)` shows the value at once; one write runs at a time, and edits made meanwhile collapse to the newest, which is written next. When a save fails, `value` goes back to what is stored, `failure` keeps the refused input, and `retry()` saves it again. `refresh(_:)` takes a value read from outside, ignored while a write runs or waits. Before a window closes or the app quits, `flush()` waits until everything is saved or refused. An optional `quietTime` waits for a pause in the edits.

Updaters and hotkey recorders come from libraries.

```swift
import BasaltApp

@main struct MenuApp: App {
  @State private var windows = WindowCoordinator()

  var body: some Scene {
    MenuBarExtra {
      Button("Settings") { windows.open(id: "settings") }
    } label: {
      MenuLabel(windows: windows)
    }
    Window("Settings", id: "settings") {
      Form { LoginItemRow() }.formStyle(.grouped)
    }
  }
}

struct MenuLabel: View {
  let windows: WindowCoordinator
  @Environment(\.openWindow) private var openWindow

  var body: some View {
    Image(systemName: "star").onAppear { windows.install(openWindow) }
  }
}

let token = KeychainItem(service: "com.example.app", account: "token")
try token.save("secret")
```

A stepper that saves:

```swift
struct SpeedRow: View {
  @State private var speed: LatestWrite<Int>

  init(stored: Int, save: @escaping @Sendable (Int) async throws -> Void) {
    _speed = State(initialValue: LatestWrite(stored, quietTime: .milliseconds(500), write: save))
  }

  var body: some View {
    Stepper("Speed: \(speed.value)", value: Binding(get: { speed.value }, set: { speed.set($0) }))
    if let failure = speed.failure {
      NoticeStrip(.bad, "\(failure.refused) was not saved") {
        Button("Retry") { speed.retry() }
      }
    }
  }
}
```

## Charts

`ChartView` shows a line or bar chart, drawn by basalt-ui, inside your SwiftUI app on macOS 26 and iOS 26.

Build a `ChartPayload`: `.line` or `.bar`, title, unit, and named series of points (`x` label string, `y` number or `nil`). A `nil` y or missing label is a gap. The chart is as tall as its content, follows light, dark and increased contrast, and loads nothing from the network. Its web sandbox keeps snapshot pictures blank.

```swift
ChartView(
  ChartPayload(
    kind: .line, title: "Jobs per day", unit: "jobs",
    series: [.init(name: "Done", points: [.init(x: "Mon", y: 4), .init(x: "Tue", y: nil)])]))
```

## Web island

`WebIsland` safely shows one web page inside a native view on macOS 26 and iOS 26, as tall as its content. It loads without a network, in a non-persistent store, and only followed web, mail or phone links (plus link schemes you name) leave it. The host sets `data-theme` and `data-contrast` on the page's root element; the page brings its own CSS and takes data through `window.basalt.render(payload)`.

```swift
let pages = WebIslandConfiguration(bundle: .module) // the folder of .process resources is the bundle's root

WebIslandView(payloadJSON: json) { appearance in
  WebIsland(page: "chart.html", configuration: pages, appearance: appearance)
}
```

To serve your own HTML, write a `WebIslandPageSource`, which gives each page its Content-Security-Policy.

## Snapshots

Your app can draw its Mac views to PNG files without showing a window, and the run fails when a picture is empty or cut off. Link `BasaltUITesting` to tests or a separate snapshot build, never the release; `App --ui-snapshot <dir>` writes each listed view as 2x PNGs, light and dark, at normal and smallest width, without taking focus. It exits 1 if any picture failed, otherwise 0 (without the flag, the app starts normally); for one picture, as in a test, use `SnapshotRenderer`: `settle()`, `png()` (throws `SnapshotError`), `close()`.

```swift
import BasaltUITesting

@main
enum SnapshotEntry {
  static func main() {
    let isSnapshotRun = SnapshotCommand.run { directory in
      await SnapshotVariants([
        SnapshotVariant("settings", width: 640, smallestWidth: 460, title: "Settings") { SettingsView() },
        SnapshotVariant("menu", width: 320, surface: .popover) { MenuView() },
      ]).write(to: directory)
    }
    if !isSnapshotRun { MyApp.main() }
  }
}
```

Glass is approximated: its labels keep their real colour, but the glass shape is missing and the sidebar sits on a flat panel, so check glass in the running app. Web content such as `WebIsland` stays blank.

The same list of views also gives iPhone app pictures, drawn by the simulator. Call `SnapshotVariants([...]).write(to:)` in a unit test your app hosts; it returns how many pictures failed. Each view gives four PNGs: light, dark, light at 375 pt (the smallest iPhone) and light with large text. The system draws the window, so controls and glass look as in the app. Empty pictures and too-wide views fail, even inside lists or navigation stacks. `SnapshotVariant("settings", height: 874) { SettingsView() }` draws a whole screen; without `height`, pictures fit their content.

## Tests

`BasaltUITesting` has test helpers for faults that compilers and ordinary tests miss. They throw `HelperFailure` and work with any test library. Link them only into test or snapshot builds, never a release.

- `GatedWrite` (Mac and iPhone): `secondEditWins` checks two quick edits, `failedEditKeepsInput` a failed save.
- `visitsDoNotGrow` (Mac and iPhone): after 20 visits, no model stays alive.
- `ManualClock` (Mac and iPhone): a `Clock` that moves only when the test advances it, and counts the wakeups.
- `changes(of:during:)` (Mac and iPhone): how often an observed value changed, so how often a view would redraw.
- `HostedView` (Mac): hosts a view off screen.
- `focusReturns(in:open:close:)` (Mac): checks that focus comes back.
- `accessibilityFindings(in:)` (Mac): lists unnamed actionable elements and those under 24 pt.
- `MotionProbe`, with `.motionProbe(_:value:)`: `expectNoJump(distance:)` checks a reversed animation; `expectStill(at:)`, with `.reduceMotion(forTesting:)`, checks Reduce Motion.

[rules/apple-ui.md](rules/apple-ui.md) lists the rules your app can copy, each with its check or "no check". A test that uses a live window, checks focus or motion, or waits with a limit runs alone, not beside other suites.

## Starting an app

One command makes a Mac or an iPhone app that already passes its own checks, so your first hour goes into the app itself. Run `tools/new.ts` in a basalt-swift checkout with `--mac` or `--ios`. It refuses a non-empty output folder and a name that is no Swift type name.

```sh
bun tools/new.ts MyApp --mac --bundle-id com.example.myapp --out ../my-app
bun tools/new.ts MyApp --ios --bundle-id com.example.myapp --out ../my-app
```

The macOS 26 app has a menu bar popover, a list-and-detail main window and settings; the last window, selection and size survive restarts. You get a tested local model/logic package, a `make check` gate, `make snapshots` window pictures and CI.

The iOS 26 app has a list with search, a detail and settings. The open detail comes back after a restart, and a link to an item wins over it. Both apps share one tested local package for model and logic. On iOS, `make check` runs the tests, draws every view and runs Apple's accessibility audit in one step on an existing simulator. Signing for phones isn't set up: choose your team in Xcode.

Files are staged, uncommitted and yours: basalt-swift never rewrites its template files. Signing values come from the environment. `--gallery` adds a window or screen showing every component; `--package <path>` replaces the pinned basalt-swift commit with a local checkout.

## Updating an app

To move your app to a new basalt-swift version and get the matching agent rules, run `tools/adopt.ts` in a basalt-swift checkout:

```sh
bun tools/adopt.ts ../my-app                  # the head of origin/master, fetched first
bun tools/adopt.ts ../my-app --rev <commit>   # another commit of origin/master
bun tools/adopt.ts ../my-app --check          # change nothing, exit 1 when pins and rules disagree
```

It sets the revision in every tracked `project.yml` and `Package.swift` that names basalt-swift, writes that commit's rules to `.claude/rules/basalt-swift.md` and prints the commits in between. It neither commits nor builds.

Your app's CI has no basalt-swift checkout, so add this Makefile target. Without network or bun, it checks that the pins and the rules file name one commit: Indent the recipe lines with a tab.

```make
basalt-pin:
	@r=$$(sed -n 's/^basalt-swift: //p' .claude/rules/basalt-swift.md); m() { git grep -lz jkrumm/basalt-swift -- '*project.yml' '*Package.swift'; }; \
	  test -n "$$r" && m | grep -q . && ! m | xargs -0 grep -L "$$r" | grep .
```

## Tokens

`BasaltTokens` holds every raw value for code that needs one outside a view. `make tokens` rewrites the Swift tokens from the basalt-ui version pinned in `tools/package.json`; never edit the generated file by hand. `make check` is the whole gate and fails when the file is stale.
