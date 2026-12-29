# basalt-swift

basalt-swift is one Swift package that gives an iPhone or Mac app the basalt look: import `BasaltUI` and take colours, type sizes, spacing and glass from `Theme`. It is generated from the tokens of [basalt-ui](https://github.com/jkrumm/basalt-ui) and built on Apple's own controls. It holds the theme today; components follow.

For your agent: add basalt-swift, `import BasaltUI`, style with `Theme`.

## Install

Needs Swift 6.2, macOS 15 or iOS 26. There are no release tags yet, so pin a commit (its revision).

```swift
dependencies: [
  .package(url: "https://github.com/jkrumm/basalt-swift", revision: "<commit>")
],
targets: [
  .target(name: "App", dependencies: [.product(name: "BasaltUI", package: "basalt-swift")])
]
```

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

## Tokens

`BasaltTokens` holds every raw value for code that needs one outside a view. `make tokens` rewrites the Swift tokens from the basalt-ui version pinned in `tools/package.json`; never edit the generated file by hand. `make check` is the whole gate and fails when the file is stale.
