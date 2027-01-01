# __NAME__: agent rules

An iPhone app for iOS 26 with a list, a detail and Settings, on basalt-swift.

- `make check` is the gate and what CI runs. Its one simulator step runs all tests and draws every view into
  `.build/snapshots`: look at the pictures after a change of a view. `make snapshots` only draws them.
- It uses an existing simulator, the one named in `SIMULATOR`, and creates none.
- `App/` is wiring: the scene, and saving when the app leaves the screen. Everything else is in `__NAME__Kit/`:
  - `__NAME__Kit`: model and logic, no SwiftUI. The store is behind the port `ItemStore`.
  - `__NAME__UI`: the views. They get their model from outside and open no file.
  - `__NAME__Fakes`: the store and sample data for tests and pictures. The app never links it.
- `Tests/Unit` runs inside the app and holds the pictures, `Tests/UI` starts the app and runs Apple's accessibility audit.
- A new screen gets a line in `Pictures`. A picture that is empty or wider than the screen fails.
- The open item is the model's selection. `Session` remembers it; a link (`ItemLink`) wins over it.
- An edit goes through `ItemEditor`: a failed save keeps the input, also after the user has opened another item.
- A file that cannot be read is an error on screen, never an empty list, and nothing is written over it.
- Views use `Theme`; motion goes through `basaltAnimation` or `withBasaltAnimation`. A hit target is at least 44 pt.
- A permission needs its reason in `project.yml`, an API on Apple's list its entry in `App/PrivacyInfo.xcprivacy`.
- `__NAME__.xcodeproj` and `Info.plist` are generated from `project.yml` and not committed.
- No team id, certificate name or profile in a file.
# __IF_PIN__
- `.claude/rules/basalt-swift.md` holds basalt-swift's rules at the pinned commit. Its `tools/adopt.ts` moves the pins and
  that file together; edit neither by hand.
# __END__
