// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "basalt-swift",
  defaultLocalization: "en",
  platforms: [.macOS(.v15), .iOS(.v26)],
  products: [
    .library(name: "BasaltUI", targets: ["BasaltUI"]),
    .library(name: "BasaltApp", targets: ["BasaltApp"]),
    .library(name: "BasaltUITesting", targets: ["BasaltUITesting"]),
  ],
  targets: [
    .target(name: "BasaltUI", resources: [.process("Resources")]),
    // What an app does around its views: login item, windows and Dock icon, Keychain, saving a value.
    .target(name: "BasaltApp", dependencies: ["BasaltUI"], resources: [.process("Resources")]),
    // For an app's tests and its snapshot build, never its release. Its snapshot files must not import Testing or XCTest:
    // the snapshot build links them.
    .target(name: "BasaltUITesting", dependencies: ["BasaltUI"]),
    .testTarget(
      name: "BasaltUITests", dependencies: ["BasaltUI", "BasaltUITesting"], resources: [.copy("Fixtures/WebIsland")]),
    .testTarget(name: "BasaltAppTests", dependencies: ["BasaltApp"]),
    .testTarget(name: "BasaltUITestingTests", dependencies: ["BasaltUITesting", "BasaltUI", "BasaltApp"]),
  ],
  swiftLanguageModes: [.v6]
)
