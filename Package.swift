// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "basalt-swift",
  defaultLocalization: "en",
  platforms: [.macOS(.v15), .iOS(.v26)],
  products: [
    .library(name: "BasaltUI", targets: ["BasaltUI"]),
    .library(name: "BasaltUITesting", targets: ["BasaltUITesting"]),
  ],
  targets: [
    .target(name: "BasaltUI", resources: [.process("Resources")]),
    // Helpers for an app's own test target; never linked into an app.
    .target(name: "BasaltUITesting", dependencies: ["BasaltUI"]),
    .testTarget(
      name: "BasaltUITests", dependencies: ["BasaltUI"], resources: [.copy("Fixtures/WebIsland")]),
  ],
  swiftLanguageModes: [.v6]
)
