# basalt-swift: agent rules

One Swift package that gives Apple apps the basalt look. The tokens come from the DTCG export of basalt-ui; a gap in the
export is filed on basalt-ui, never worked around here.

- **Public repo.** No hostnames, addresses, private repo names, personal data or secrets in files, commits or issues.
- Apple's controls with basalt colours, type and spacing; no control is redrawn.
- Apps pin this package by commit, so a red master reaches nobody.
- Conventional commits with an empty scope, straight to `master`.
- `make check` is the gate and boots no simulator. Its tests run on the Mac only, and its `build-ios` step compiles the
  UIKit side. `make starter-check PLATFORM=ios` is what draws and tests the iPhone side.
- `make lint` runs swift format, the pinned SwiftLint and `basalt-swift-standard check`; `.swiftlint.base.yml` and
  `.swift-format` come from `basalt-config` (`basalt-swift-standard write`), so paths and exceptions go into `.swiftlint.yml`.
- A lint excuse is one line with its reason: `// swiftlint:disable:next <rule> - <reason>`.
- A suite that watches frames or keyboard focus, or waits with a limit, is named in `TIMED_TESTS` (Makefile): it runs alone.
- Warnings are errors only under `BASALT_STRICT`, which the Makefile's `STRICT` sets: Xcode 26.6 cannot build an app
  against a package that sets them always. `make consumer-check` builds such an app; CI runs it in `starter`.
- CI's Xcode is older than a current Mac's: an API newer than its SDK breaks there first.
- To take a newer basalt-ui, change the pin in `tools/package.json` and `web/package.json`, run `bun install` in both, then
  `make tokens`, which rewrites `tools/dtcg/` and `BasaltTokens.generated.swift`, and `make web-build`.
- A renamed or removed part is changed in basalt-ui's `platforms.json` too: `tools/platforms.test.ts` fails on a name it lacks.
- A document, long text to read, is `DocumentText`: one text view, so a selection runs across its blocks. It parses no markdown.
- `Web/` is the one web view. A page comes only from a `WebIslandPageSource` with its policy, the bridge runs in its own
  content world, and the island knows no payload type: what an app needs goes through root values, bridge scripts and messages.
  Its page tests run on the Mac only.
- `web/` is the source of `ChartView`'s page; its build is committed in `Resources/Chart` (`make web-build` writes it, `make check`
  fails on drift and above 1.5 MB gzip). `web/src/payload.ts` and `ChartPayload` change together, with the shared fixture.
- `BasaltApp` holds what several apps write around their views: login item, windows and Dock icon, Keychain, saving one
  value (`LatestWrite`). No updater and no
  hotkey recorder: apps have them from libraries. The login item, `NSApp` and the Keychain each sit behind a port, and no test
  registers an app or touches the real Keychain. `KeychainItem.swift` and `LatestWrite.swift` compile for iOS too, the
  rest is Mac only.
- AppKit answers `canBecomeMain` with no for a minimised window, so `WindowCoordinator` judges that one by its kind.
- `tools/adopt.ts` moves an app's pin and copies `rules/apple-ui.md` into it. It reads the pins in place (`tools/src/pins.ts`)
  and replaces the revision alone; the README's Makefile check is what an app's CI runs, and a test runs it.
- `tools/new.ts` makes a new Mac or iPhone app from `tools/templates/`; what it makes belongs to that app and is never
  written again. What both kinds have stands once in `templates/shared`, with `__IF_MAC__` and `__IF_IOS__` around a
  difference. A component needs an entry in the gallery template, or `make check` fails.
- `make starter-check` makes that app, runs its gate and draws every component; `PLATFORM=ios` does it for the iPhone, on
  an existing simulator. It builds for minutes, so it is no part of `make check`, and CI runs it as `starter` and
  `starter-ios`. The pictures stay in `.build/starter-snapshots/`.
- CI runs `starter-ios` on a push only for the paths `basalt-changed.json` names for it (the iPhone starter and its
  harness, not the package's other sources), and once a day for everything else.
- A test of the iPhone side of `BasaltUITesting` is named `Phone…`, stands under `#if os(iOS)` in `Tests/BasaltUITestingTests` and in
  `PHONE_TESTS` of `tools/starter-check.ts`, which runs it inside the app it makes.
- `BasaltCore` holds the theme, the status views and the Mac tooltip for a small app: it gets no resource beyond its strings and depends on
  nothing here. `BasaltApp` depends on it and never on `BasaltUI`.
  `DocumentText` is the target `BasaltDocument`, on `BasaltCore` alone: in `BasaltCore` its text view would stay in every
  small app. `BasaltUI` re-exports both, and shared internals between the two are `package`.
- `macTextScale` is read by `macFont` and `themeFont`, on a Mac only. `DocumentText` takes its own `textScale` instead.
- Views use `Theme`, not `BasaltTokens` or a literal. `Spacing.swift` is written by hand: the export has no such steps.
- The floors are macOS 15 and iOS 26. Glass goes through `themeGlass` and `themeGlassButton`: `ThemeGlass.swift` is the
  only file that asks for the system version.
- AppKit hands out no high-contrast appearance by name, so a test can check which value is chosen, not the drawing.
- `ImageRenderer` draws no system glass, and a Mac picture from `BasaltUITesting` only approximates it (labels in their
  color, no glass shape): look at it in a running app. The iPhone pictures show the real glass.
- `Sources/BasaltUITesting` imports neither Testing nor XCTest: an app's snapshot build links the module, so a helper
  throws `HelperFailure`. Private AppKit names stand only in `SnapshotAppKit.swift`, and a missing one must change nothing.
- A test helper is tested twice in `Tests/BasaltUITestingTests`: on a view that passes and on a broken one it must catch.
- `rules/apple-ui.md` is what apps copy: a rule names the helper that checks it, or "no check".
- A change to the renderer: run `swift test --filter Snapshot`, then look at `.build/snapshots/`. No reference pictures:
  they match one system version.
- A string in `Localizable.xcstrings` needs a German translation, or a test fails. Read it with `bundle: #bundle`.
