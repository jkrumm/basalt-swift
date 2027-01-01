import SwiftUI

public enum SnapshotAppearance: String, CaseIterable, Sendable {
  case light, dark
}

/// One view to draw, with the widths it has to work at.
@MainActor
public struct SnapshotVariant {
  let name: String
  let widths: [CGFloat]
  let height: CGFloat?
  let view: @MainActor () async throws -> AnyView
  #if os(macOS)
    let surface: SnapshotSurface
    let title: String

    /// - Parameters:
    ///   - smallestWidth: The narrowest the window gets; nil for a view of one width.
    ///   - height: nil makes the window as tall as its content.
    ///   - view: Called once per picture, so no picture sees the state another one left behind.
    public init(
      _ name: String, width: CGFloat, smallestWidth: CGFloat? = nil, height: CGFloat? = nil,
      surface: SnapshotSurface = .window, title: String = "", view: @escaping @MainActor () async throws -> some View
    ) {
      self.name = name
      widths = [width] + [smallestWidth].compactMap { $0 }.filter { $0 != width }
      self.height = height
      self.surface = surface
      self.title = title
      self.view = { AnyView(try await view()) }
    }
  #else
    /// - Parameters:
    ///   - width: A current iPhone's, unless the view is made for another one.
    ///   - smallestWidth: The narrowest iPhone that iOS 26 runs on; nil for a view of one width.
    ///   - height: nil makes the window as tall as its content; a whole screen needs one.
    ///   - view: Called once per picture, so no picture sees the state another one left behind.
    public init(
      _ name: String, width: CGFloat = 402, smallestWidth: CGFloat? = 375, height: CGFloat? = nil,
      view: @escaping @MainActor () async throws -> some View
    ) {
      self.name = name
      widths = [width] + [smallestWidth].compactMap { $0 }.filter { $0 != width }
      self.height = height
      self.view = { AnyView(try await view()) }
    }
  #endif
}

/// An app's list of pictures. On the Mac each view is drawn in light and dark, at its normal and its smallest width; on
/// the iPhone in light and dark, at the smallest width in light, and in light with large text.
@MainActor
public struct SnapshotVariants {
  private let variants: [SnapshotVariant]

  public init(_ variants: [SnapshotVariant]) {
    self.variants = variants
  }

  /// Writes `<name>-<width>-<light|dark>.png` for each picture, `-large` after it for large text, and prints one line
  /// for it. Other files in the folder stay.
  ///
  /// - Returns: How many pictures failed.
  public func write(to directory: URL) async -> Int {
    do {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    } catch {
      print("FAILED \(directory.path): \(error)")
      return 1
    }
    var failures = 0
    for variant in variants {
      for look in variant.looks {
        let file = "\(variant.name)-\(look.suffix).png"
        let target = directory.appending(path: file)
        // A failed picture must not leave the last run's file to be taken for it.
        try? FileManager.default.removeItem(at: target)
        do {
          try await variant.draw(look).write(to: target)
          print(file)
        } catch {
          print("FAILED \(file): \(error)")
          failures += 1
        }
      }
    }
    return failures
  }
}

/// One picture of a variant.
private struct SnapshotLook {
  let width: CGFloat
  let appearance: SnapshotAppearance
  var isLargeText = false

  var suffix: String { "\(Int(width))-\(appearance.rawValue)\(isLargeText ? "-large" : "")" }
}

extension SnapshotVariant {
  fileprivate var looks: [SnapshotLook] {
    #if os(macOS)
      widths.flatMap { width in
        SnapshotAppearance.allCases.map { SnapshotLook(width: width, appearance: $0) }
      }
    #else
      SnapshotAppearance.allCases.map { SnapshotLook(width: widths[0], appearance: $0) }
        + widths.dropFirst().map { SnapshotLook(width: $0, appearance: .light) }
        + [SnapshotLook(width: widths[0], appearance: .light, isLargeText: true)]
    #endif
  }

  /// One window per picture: a window that changes its appearance keeps parts of a sidebar in the old one.
  fileprivate func draw(_ look: SnapshotLook) async throws -> Data {
    #if os(macOS)
      let renderer = SnapshotRenderer(
        try await view(), width: look.width, height: height, surface: surface, appearance: look.appearance,
        title: title)
    #else
      let renderer = try await SnapshotRenderer(
        try await view(), width: look.width, height: height, appearance: look.appearance,
        textSize: look.isLargeText ? .accessibility2 : .large)
    #endif
    defer { renderer.close() }
    await renderer.settle()
    return try renderer.png()
  }
}
