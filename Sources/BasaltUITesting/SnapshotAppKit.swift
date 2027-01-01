#if os(macOS)
  import AppKit

  // Every private name of AppKit and Core Animation the renderer knows stands in this file. One that a system does not
  // have changes nothing: its part of the picture is drawn as the system draws it.

  /// A window that draws as the active one while the focus stays where it is.
  final class OffscreenWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    // The public answers above leave a prominent button grey: the controls ask for the first two, the title bar for the
    // third.
    @objc(hasKeyAppearance) var drawsAsKey: Bool { true }
    @objc(hasMainAppearance) var drawsAsMain: Bool { true }
    @objc(_hasActiveAppearance) var drawsAsActive: Bool { true }

    /// AppKit would pull a window that is entirely off screen back onto one.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
  }

  /// SwiftUI builds its accessibility tree only once an assistive app asks for it. This says one did, for this process.
  @MainActor
  func requestAccessibilityTree() {
    let set = NSSelectorFromString("accessibilitySetValue:forAttribute:")
    guard NSApplication.shared.responds(to: set) else { return }
    NSApplication.shared.perform(set, with: true as NSNumber, with: "AXEnhancedUserInterface" as NSString)
  }

  /// Draws a view without the system's glass. `cacheDisplay` paints every glass view (the sidebar's panel, a toolbar
  /// button) as an opaque white shape over its content and the sidebar's backdrop black. So the glass is hidden while the
  /// view is drawn, and the sidebar is drawn apart and laid over a flat panel in the window's appearance.
  @MainActor
  struct SnapshotGlass {
    private static let glassName = "GlassEffectView"
    private static let panelName = "Container"
    private static let backdropName = "BlurryAlleywayView"
    private static let sidebarName = "SidebarStyleContext"
    private static let glassFilterName = "glassBackground"
    private static let panelRadius: CGFloat = 18

    let window: NSWindow

    func bitmap(of view: NSView) -> NSBitmapImageRep? {
      let glass = Self.find(Self.glassName, in: view)
      let backdrops = Self.find(Self.backdropName, in: view)
      let sidebar = Self.find(Self.sidebarName, in: view).first
      let sidebarBitmap = sidebar.flatMap(draw)

      let hidden = (glass + backdrops).filter { !$0.isHidden }
      for view in hidden { view.isHidden = true }
      let bitmap = draw(view)
      for view in hidden { view.isHidden = false }

      bitmap?.draw(in: window.effectiveAppearance) { context in
        NSColor.windowBackgroundColor.setFill()
        for backdrop in backdrops { backdrop.convert(backdrop.bounds, to: view).fill() }
        NSColor.controlBackgroundColor.setFill()
        for panel in glass where Self.name(of: panel).contains(Self.panelName) {
          let rect = panel.convert(panel.bounds, to: view)
          NSBezierPath(roundedRect: rect, xRadius: Self.panelRadius, yRadius: Self.panelRadius).fill()
        }
        if let sidebar, let image = sidebarBitmap?.cgImage {
          context.draw(image, in: sidebar.convert(sidebar.bounds, to: view))
        }
      }
      return bitmap
    }

    /// The view as `cacheDisplay` draws it, with the labels that lie on glass in their real color.
    private func draw(_ view: NSView) -> NSBitmapImageRep? {
      guard let bitmap = NSBitmapImageRep.empty(size: view.bounds.size) else { return nil }
      CATransaction.begin()
      CATransaction.setDisableActions(true)
      let glass = view.layer.map(Self.glassLayers) ?? []
      for layer in glass { layer.isHidden = true }
      let labels = view.layer.map(VibrantLabel.all) ?? []
      for label in labels { label.layer.isHidden = true }
      window.effectiveAppearance.performAsCurrentDrawingAppearance {
        view.cacheDisplay(in: view.bounds, to: bitmap)
      }
      for label in labels { label.layer.isHidden = false }
      bitmap.draw(in: window.effectiveAppearance) { context in
        for label in labels { label.draw(in: context) }
      }
      for layer in glass { layer.isHidden = false }
      CATransaction.commit()
      return bitmap
    }

    /// The glass that SwiftUI draws with layers alone, behind a glass button and its label. While one is visible,
    /// `cacheDisplay` leaves out everything else that the same view draws.
    private static func glassLayers(in root: CALayer) -> [CALayer] {
      (root.sublayers ?? []).flatMap { layer in
        guard !layer.isHidden else { return [CALayer]() }
        let isGlass = (layer.sublayers ?? []).contains { sublayer in
          (sublayer.filters ?? []).contains { ($0 as? NSObject)?.value(forKey: "name") as? String == glassFilterName }
        }
        return isGlass ? [layer] : glassLayers(in: layer)
      }
    }

    private static func name(of view: NSView) -> String { String(describing: type(of: view)) }

    /// Every view from `root` down whose class name contains `part`, outermost first.
    private static func find(_ part: String, in root: NSView) -> [NSView] {
      (name(of: root).contains(part) ? [root] : []) + root.subviews.flatMap { find(part, in: $0) }
    }
  }

  /// A text or symbol on glass. Its layer holds only a black or white mask; the color is in the layer's filter, a matrix
  /// that turns what lies behind the mask into the label's color. `cacheDisplay` leaves filters out and would draw the
  /// bare mask: black text in dark mode, white symbols in light mode.
  @MainActor
  private struct VibrantLabel {
    private static let filterName = "vibrantColorMatrix"
    private static let matrixKey = "inputColorMatrix"

    let layer: CALayer
    /// Four rows of red, green, blue, alpha and a constant.
    private let matrix: [Float]
    private let root: CALayer
    /// The part of `root` that the layers above leave visible.
    private let clip: CGRect
    private let opacity: Float

    static func all(in root: CALayer) -> [VibrantLabel] {
      all(in: root, root: root, clip: root.bounds, opacity: 1)
    }

    private static func all(in layer: CALayer, root: CALayer, clip: CGRect, opacity: Float) -> [VibrantLabel] {
      guard !layer.isHidden else { return [] }
      if let matrix = matrix(of: layer) {
        return [VibrantLabel(layer: layer, matrix: matrix, root: root, clip: clip, opacity: opacity)]
      }
      let inner = layer.masksToBounds ? clip.intersection(root.convert(layer.bounds, from: layer)) : clip
      return (layer.sublayers ?? []).flatMap {
        all(in: $0, root: root, clip: inner, opacity: opacity * layer.opacity)
      }
    }

    private static func matrix(of layer: CALayer) -> [Float]? {
      let filter = layer.filters?.lazy.compactMap { $0 as? NSObject }
        .first { $0.value(forKey: "name") as? String == filterName }
      guard let value = filter?.value(forKey: matrixKey) as? NSValue else { return nil }
      var matrix = [Float](repeating: 0, count: 20)
      let size = matrix.count * MemoryLayout<Float>.size
      var stored = 0
      NSGetSizeAndAlignment(value.objCType, &stored, nil)
      guard stored == size else { return nil }
      value.getValue(&matrix, size: size)
      return matrix
    }

    /// The label's color over the window's plain background, which stands in for what the glass would show.
    private var color: CGColor {
      let behind = NSColor.windowBackgroundColor.usingColorSpace(.sRGB)
      let input = [behind?.redComponent, behind?.greenComponent, behind?.blueComponent, 1, 1].map { Float($0 ?? 1) }
      let output = (0..<4).map { row in
        let sum = zip(input, matrix[(row * 5)...]).reduce(Float(0)) { $0 + $1.0 * $1.1 }
        return CGFloat(min(1, max(0, sum)))
      }
      return CGColor(srgbRed: output[0], green: output[1], blue: output[2], alpha: output[3])
    }

    /// - Parameter context: Has the size of `root` and its origin at the bottom left.
    func draw(in context: CGContext) {
      context.saveGState()
      defer { context.restoreGState() }
      if root.contentsAreFlipped() {
        context.translateBy(x: 0, y: root.bounds.height)
        context.scaleBy(x: 1, y: -1)
      }
      context.clip(to: clip)
      let frame = root.convert(layer.bounds, from: layer)
      context.setAlpha(CGFloat(opacity))
      context.beginTransparencyLayer(auxiliaryInfo: nil)
      context.saveGState()
      if layer.contentsAreFlipped() == root.contentsAreFlipped() {
        context.translateBy(x: frame.minX, y: frame.minY)
      } else {
        context.translateBy(x: frame.minX, y: frame.maxY)
        context.scaleBy(x: 1, y: -1)
      }
      context.translateBy(x: -layer.bounds.minX, y: -layer.bounds.minY)
      layer.render(in: context)
      context.restoreGState()
      context.setBlendMode(.sourceIn)
      context.setFillColor(color)
      context.fill(clip)
      context.endTransparencyLayer()
    }
  }
#endif
