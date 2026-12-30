#if os(macOS)
  import AppKit
  import SwiftUI

  /// One view to draw, with the widths it has to work at.
  @MainActor
  public struct SnapshotVariant {
    let name: String
    let widths: [CGFloat]
    let height: CGFloat?
    let surface: SnapshotSurface
    let title: String
    let view: @MainActor () async throws -> AnyView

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
  }

  /// An app's list of pictures: each view in light and dark, at its normal and its smallest width.
  @MainActor
  public struct SnapshotVariants {
    private let variants: [SnapshotVariant]

    public init(_ variants: [SnapshotVariant]) {
      self.variants = variants
    }

    /// Writes `<name>-<width>-<light|dark>.png` for each picture and prints one line for it. Other files in the folder stay.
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
        for width in variant.widths {
          for appearance in SnapshotAppearance.allCases {
            let file = "\(variant.name)-\(Int(width))-\(appearance.rawValue).png"
            let target = directory.appending(path: file)
            // A failed picture must not leave the last run's file to be taken for it.
            try? FileManager.default.removeItem(at: target)
            do {
              try await draw(variant, width: width, appearance: appearance).write(to: target)
              print(file)
            } catch {
              print("FAILED \(file): \(error)")
              failures += 1
            }
          }
        }
      }
      return failures
    }

    /// One window per picture: a window that changes its appearance keeps parts of a sidebar in the old one.
    private func draw(_ variant: SnapshotVariant, width: CGFloat, appearance: SnapshotAppearance) async throws -> Data {
      let renderer = SnapshotRenderer(
        try await variant.view(), width: width, height: variant.height, surface: variant.surface,
        appearance: appearance, title: variant.title)
      defer { renderer.close() }
      await renderer.settle()
      return try renderer.png()
    }
  }
#endif
