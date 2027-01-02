# Apple UI rules

For the agent rules of an app that uses basalt-swift. Every rule names what checks it, or says "no check": then only a
person or a review sees it break.

The helpers are in the `BasaltUITesting` product, for test targets. They throw `HelperFailure` and work with any test
library. `HostedView`, which most of them need, and everything that takes one is Mac only.

## Edits and saving

| Rule | Check |
|-|-|
| Two quick edits end on the second one, however the writes answer. `LatestWrite` does this. | `GatedWrite.secondEditWins` |
| A failed save keeps the input the user typed. | `GatedWrite.failedEditKeepsInput` |
| No `try?` on a write the user asked for. | no check |

## Focus and motion

| Rule | Check |
|-|-|
| Closing a search, sheet or palette returns the keyboard focus to where it was. | `focusReturns(in:open:close:)` |
| Animate with `basaltAnimation`, not `.animation`, so motion stands still under Reduce Motion. | `MotionProbe.expectStill` with `reduceMotion(forTesting:)` |
| In an action, animate with `withBasaltAnimation`, not `withAnimation`. It reads the system's setting, which `reduceMotion(forTesting:)` does not set. | SwiftLint `raw_animation` |
| A change that turns round halfway does not jump: one view identity through the animation. | `MotionProbe.expectNoJump` |
| Selection and navigation move with one spring, `Theme.Motion.selection`. | no check |

## Accessibility

| Rule | Check |
|-|-|
| Every actionable element has a name. | `accessibilityFindings(in:)` |
| A button that shows only an icon on the Mac has `.macTooltip`, never `.help` beside it, and keeps its own label. | no check |
| A hit target is at least 24 pt on the Mac. | `accessibilityFindings(in:)` |
| A hit target is at least 44 pt on the iPhone. | no check |

## Memory, documents and windows

| Rule | Check |
|-|-|
| Opening and closing a screen many times keeps no model alive. | `visitsDoNotGrow` |
| A document is a real text view (`DocumentText`), so a selection runs across its blocks and find works. | no check |
| A Mac app comes back where it was left: window, selection and scroll position. | no check |

## Wakeups and requests

| Rule | Check |
|-|-|
| An idle hour has a wakeup budget and a test. Wait for the first sleep, then advance. | `ManualClock` |
| A screen's start has a request budget. | no check: the app's own fake counts them |
| A change the user sees once writes the observed property once. | `changes(of:during:)` |

## Running the tests

| Rule | Check |
|-|-|
| A test that uses a live window (`HostedView`), checks focus or motion, or waits with a limit runs alone, because beside other suites its windows and timers fail at random: name its suites in a list and run that list apart from the rest with `swift test --no-parallel --filter`, as basalt-swift's `TIMED_TESTS` does. | no check |

## Pictures

| Rule | Check |
|-|-|
| A screen fits the smallest iPhone, in light, dark and with large text. | `SnapshotVariants` in a test the app hosts |
| The scale is read from the window or the environment, never written down. | no check |
| A picture shown 1:1 has one image pixel per device pixel. | no check |
| No decode and no thumbnail work on the main actor. | no check |
| Visible cells are served before the cells beyond them. | no check |
