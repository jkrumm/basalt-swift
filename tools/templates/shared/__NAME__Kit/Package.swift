// swift-tools-version: 6.2
import PackageDescription

let strict: [SwiftSetting] = [.treatAllWarnings(as: .error)]

let package = Package(
  name: "__NAME__Kit",
  // __IF_MAC__
  platforms: [.macOS(.v26)],
  // __IF_IOS__
  platforms: [.iOS(.v26)],
  // __END__
  products: [
    .library(name: "__NAME__Kit", targets: ["__NAME__Kit"]),
    .library(name: "__NAME__UI", targets: ["__NAME__UI"]),
    // __IF_IOS__
    .library(name: "__NAME__Fakes", targets: ["__NAME__Fakes"]),
    // __END__
  ],
  dependencies: [
    // __IF_PIN__
    .package(url: "https://github.com/jkrumm/basalt-swift", revision: "__REVISION__"),
    // __IF_LOCAL__
    .package(name: "basalt-swift", path: "__PACKAGE__"),
    // __END__
  ],
  targets: [
    // Model and logic, with the store behind a port.
    .target(
      name: "__NAME__Kit", dependencies: [.product(name: "BasaltApp", package: "basalt-swift")],
      swiftSettings: strict),
    .target(
      name: "__NAME__UI",
      dependencies: [
        "__NAME__Kit", .product(name: "BasaltApp", package: "basalt-swift"),
        .product(name: "BasaltUI", package: "basalt-swift"),
      ], swiftSettings: strict),
    // For tests and pictures, never the app.
    .target(name: "__NAME__Fakes", dependencies: ["__NAME__Kit"], swiftSettings: strict),
    // __IF_MAC__
    .executableTarget(
      name: "__NAME__Snapshots",
      dependencies: [
        "__NAME__Kit", "__NAME__UI", "__NAME__Fakes", .product(name: "BasaltApp", package: "basalt-swift"),
        .product(name: "BasaltUITesting", package: "basalt-swift"),
      ], swiftSettings: strict),
    // __END__
    .testTarget(
      name: "__NAME__KitTests",
      dependencies: [
        "__NAME__Kit", "__NAME__UI", "__NAME__Fakes",
        // __IF_MAC__
        "__NAME__Snapshots",
        // __END__
        .product(name: "BasaltUITesting", package: "basalt-swift"),
      ], swiftSettings: strict),
  ],
  swiftLanguageModes: [.v6]
)
