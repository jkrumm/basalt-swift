# basalt-swift: agent rules

One Swift package that gives Apple apps the basalt look. The tokens come from the DTCG export of basalt-ui; a gap in the
export is filed on basalt-ui, never worked around here.

- **Public repo.** No hostnames, addresses, private repo names, personal data or secrets in files, commits or issues.
- Apple's controls with basalt colours, type and spacing; no control is redrawn.
- Apps pin this package by commit, so a red master reaches nobody.
- Conventional commits with an empty scope, straight to `master`.
- `make check` is the gate and what CI runs. The tests run on the Mac only, so its `build-ios` step is the one that compiles
  the UIKit side.
- CI's Xcode is older than a current Mac's: an API newer than its SDK breaks there first.
- To take a newer basalt-ui, change the pin in `tools/package.json`, run `bun install` there, then `make tokens`, which
  rewrites `tools/dtcg/` and `BasaltTokens.generated.swift`.
- `Web/` is the one web view. A page comes only from a `WebIslandPageSource` with its policy, the bridge runs in its own
  content world, and the island knows no payload type: what an app needs goes through root values, bridge scripts and messages.
  Its page tests run on the Mac only.
- Views use `Theme`, not `BasaltTokens` or a literal. `Spacing.swift` is written by hand: the export has no such steps.
- The floors are macOS 15 and iOS 26. Glass goes through `themeGlass` and `themeGlassButton`: `ThemeGlass.swift` is the
  only file that asks for the system version.
- AppKit hands out no high-contrast appearance by name, so a test can check which value is chosen, not the drawing.
- `ImageRenderer` draws no system glass: look at glass in a running app.
- A string in `Localizable.xcstrings` needs a German translation, or a test fails. Read it with `bundle: #bundle`.
