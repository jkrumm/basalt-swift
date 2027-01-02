// swift-tools-version: 6.2
import PackageDescription

// Only the Makefile sets the variable. Xcode 26.6 builds a dependency with -suppress-warnings and refuses it beside
// warnings as errors, so an app that depends on the package must get none.
let strict: [SwiftSetting] = Context.environment["BASALT_STRICT"] == nil ? [] : [.treatAllWarnings(as: .error)]

let package = Package(
  name: "basalt-swift",
  defaultLocalization: "en",
  platforms: [.macOS(.v15), .iOS(.v26)],
  products: [
    .library(name: "BasaltCore", targets: ["BasaltCore"]),
    .library(name: "BasaltDocument", targets: ["BasaltDocument"]),
    .library(name: "BasaltUI", targets: ["BasaltUI"]),
    .library(name: "BasaltApp", targets: ["BasaltApp"]),
    .library(name: "BasaltUITesting", targets: ["BasaltUITesting"]),
  ],
  targets: [
    // The theme, the status views and the Mac tooltip, without the chart page: what a small app links.
    .target(name: "BasaltCore", resources: [.process("Resources/Localizable.xcstrings")], swiftSettings: strict),
    // DocumentText. Not in BasaltCore: the linker keeps its text view in an app that never shows one.
    .target(name: "BasaltDocument", dependencies: ["BasaltCore"], swiftSettings: strict),
    // Chart is the built page of web/, a folder of its own in the bundle.
    .target(
      name: "BasaltUI", dependencies: ["BasaltCore", "BasaltDocument"],
      resources: [.process("Resources/Localizable.xcstrings"), .copy("Resources/Chart")],
      swiftSettings: strict),
    // What an app does around its views: login item, windows and Dock icon, Keychain, saving a value.
    .target(
      name: "BasaltApp", dependencies: ["BasaltCore"], resources: [.process("Resources")], swiftSettings: strict),
    // For an app's tests and its snapshot build, never its release. Its snapshot files must not import Testing or XCTest:
    // the snapshot build links them.
    .target(name: "BasaltUITesting", dependencies: ["BasaltUI"], swiftSettings: strict),
    .testTarget(
      name: "BasaltUITests", dependencies: ["BasaltCore", "BasaltDocument", "BasaltUI", "BasaltUITesting"],
      resources: [.copy("Fixtures/WebIsland"), .copy("Fixtures/Chart")], swiftSettings: strict),
    .testTarget(name: "BasaltAppTests", dependencies: ["BasaltApp", "BasaltUITesting"], swiftSettings: strict),
    .testTarget(
      name: "BasaltUITestingTests", dependencies: ["BasaltUITesting", "BasaltUI", "BasaltApp"], swiftSettings: strict),
  ],
  swiftLanguageModes: [.v6]
)
