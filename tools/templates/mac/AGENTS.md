# __NAME__: agent rules

A menu bar app for macOS 26 with a main window and a Settings window, on basalt-swift.

- `make check` is the gate and what CI runs. `make snapshots` draws every window into `.build/snapshots`: look at the
  pictures after a change of a view.
- `App/` is wiring: scenes, the app delegate, what happens on quit. Everything else is in `__NAME__Kit/`:
  - `__NAME__Kit`: model and logic, no SwiftUI. The store is behind the port `ItemStore`.
  - `__NAME__UI`: the views. They get their model from outside and open no file.
  - `__NAME__Fakes`: the store and sample data for tests and pictures. The app never links it.
  - `__NAME__Snapshots`: the pictures. The app never links it.
- A new window is a case of `AppWindow`, and `App/` opens it by that case. A test fails until `Pictures` draws it.
- Windows open through `WindowCoordinator`. `Session` remembers the open windows and the selection;
  a resizable window also gets `.keepsFrame(of:)`, or its size is lost at a restart.
- An edit goes through `ItemEditor`: a failed save keeps the input, also after the user has selected another item.
- A file that cannot be read is an error on screen, never an empty list, and nothing is written over it.
- Views use `Theme`; motion goes through `basaltAnimation` or `withBasaltAnimation`.
- `__NAME__.xcodeproj` and `Info.plist` are generated from `project.yml` and not committed.
- No team id, certificate name or profile in a file: signing comes from the environment (`SIGNING` in the Makefile).
# __IF_PIN__
- `.claude/rules/basalt-swift.md` holds basalt-swift's rules at the pinned commit. Its `tools/adopt.ts` moves the pins and
  that file together; edit neither by hand.
# __END__
