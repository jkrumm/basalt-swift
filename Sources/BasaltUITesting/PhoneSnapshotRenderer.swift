#if os(iOS)
  import SwiftUI
  import UIKit

  /// Draws a SwiftUI view in a real window of the simulator and reads it back as a PNG in the screen's scale. The system
  /// draws the window, so its controls and their glass are in the picture. It needs an app to live in: run it in a unit
  /// test that an app hosts.
  ///
  /// Call ``settle(for:)``, then ``png()``, then ``close()``.
  @MainActor
  public struct SnapshotRenderer {
    private let window: UIWindow
    private let host: UIHostingController<AnyView>

    /// Waits for the app's scene, which may come after the first test has started.
    ///
    /// - Parameter height: nil makes the window as tall as its content, without the insets of a screen.
    public init(
      _ content: some View, width: CGFloat, height: CGFloat? = nil, appearance: SnapshotAppearance = .light,
      textSize: DynamicTypeSize = .large
    ) async throws {
      let scene = try await Self.scene()
      let size = CGSize(
        width: width, height: height ?? Self.fittingHeight(of: content, width: width, textSize: textSize))
      host = UIHostingController(rootView: AnyView(content))
      if height == nil { host.safeAreaRegions = [] }
      window = UIWindow(windowScene: scene)
      window.frame = CGRect(origin: .zero, size: size)
      window.overrideUserInterfaceStyle = appearance == .dark ? .dark : .light
      window.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(textSize)
      window.rootViewController = host
    }

    /// Gives SwiftUI time to lay out and to run `.task` and `onAppear`.
    public func settle(for duration: Duration = .milliseconds(500)) async {
      window.isHidden = false
      try? await Task.sleep(for: duration)
    }

    public func png() throws -> Data {
      let size = window.bounds.size
      guard size.width > 0, size.height > 0 else { throw SnapshotError.noImage }
      window.layoutIfNeeded()
      let needed = max(host.sizeThatFits(in: size).width, OverflowSearch(window: window).width)
      guard needed <= size.width + 0.5 else { throw SnapshotError.tooWide(content: needed, window: size.width) }

      let format = UIGraphicsImageRendererFormat(for: window.traitCollection)
      format.preferredRange = .standard
      var isDrawn = false
      let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
        isDrawn = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
      }
      guard isDrawn, let drawn = image.cgImage, let data = image.pngData() else { throw SnapshotError.noImage }
      guard !drawn.isSingleColor else { throw SnapshotError.singleColor }
      return data
    }

    public func close() {
      window.isHidden = true
      window.rootViewController = nil
      window.windowScene = nil
    }

    private static func scene(patience: Duration = .seconds(10)) async throws -> UIWindowScene {
      let clock = ContinuousClock()
      let deadline = clock.now + patience
      while clock.now < deadline {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        if let scene = scenes.first { return scene }
        try await Task.sleep(for: .milliseconds(50))
      }
      throw SnapshotError.noScene
    }

    /// The ideal height at this width, so text wraps and a scroll view shows all it holds.
    private static func fittingHeight(of content: some View, width: CGFloat, textSize: DynamicTypeSize) -> CGFloat {
      let sized = content.frame(width: width).fixedSize(horizontal: false, vertical: true)
        .environment(\.dynamicTypeSize, textSize)
      let host = UIHostingController(rootView: sized)
      host.safeAreaRegions = []
      return host.sizeThatFits(in: CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)).height.rounded(.up)
    }
  }

  /// Finds content that runs out of the window. A list, a form or a navigation stack takes the width it is offered
  /// whatever it holds, so the size of the root view alone does not tell. SwiftUI draws most content with layers alone, so
  /// this walks the layers, not the views.
  @MainActor
  private struct OverflowSearch {
    let window: UIWindow

    /// The width of the widest layer that draws something outside the window, 0 when there is none.
    var width: CGFloat {
      widest(in: window.layer, clip: .infinite)
    }

    private func widest(in layer: CALayer, clip: CGRect) -> CGFloat {
      guard !layer.isHidden, layer.opacity > 0 else { return 0 }
      let view = layer.delegate as? UIView
      let frame = layer.convert(layer.bounds, to: window.layer)
      // UIKit lays a text view's lines and a list's background out wider than what they show.
      if view is UITextInput { return overflow(of: frame.intersection(clip)) }
      let isBackground = view is UICollectionReusableView && !(view is UICollectionViewCell)
      // What scrolls sideways may be wider than the screen.
      if let scroll = view as? UIScrollView, scroll.contentSize.width > scroll.bounds.width + 0.5,
        scroll.showsHorizontalScrollIndicator || scroll.alwaysBounceHorizontal
      {
        return 0
      }

      // A picture cut to a smaller frame is meant to be cut; a screen, a scroll view or a row that cuts is not.
      let isCut = layer.masksToBounds && !(view is UIScrollView) && !(view is UICollectionViewCell)
      let inner = isCut && frame.width < window.bounds.width - 0.5 ? clip.intersection(frame) : clip
      let draws = layer.contents != nil || (layer.backgroundColor?.alpha ?? 0) > 0 || layer is CAShapeLayer
      let own = draws && !isBackground ? overflow(of: frame.intersection(clip)) : 0
      return (layer.sublayers ?? []).reduce(own) { max($0, widest(in: $1, clip: inner)) }
    }

    private func overflow(of frame: CGRect) -> CGFloat {
      guard !frame.isEmpty else { return 0 }
      return frame.minX < -0.5 || frame.maxX > window.bounds.width + 0.5 ? frame.width : 0
    }
  }

  extension CGImage {
    /// Whether every pixel equals the first one: a picture of nothing.
    fileprivate var isSingleColor: Bool {
      var pixels = [UInt32](repeating: 0, count: width * height)
      let isRead = pixels.withUnsafeMutableBytes { buffer in
        guard
          let context = CGContext(
            data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        return true
      }
      return !isRead || pixels.allSatisfy { $0 == pixels[0] }
    }
  }
#endif
