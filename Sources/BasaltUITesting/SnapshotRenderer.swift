#if os(macOS)
  import AppKit
  import SwiftUI

  public enum SnapshotAppearance: String, CaseIterable, Sendable {
    case light, dark
  }

  /// What the view sits in.
  public enum SnapshotSurface: Sendable {
    /// A titled window; the picture includes its title bar and toolbar.
    case window
    /// A menu bar popover: no title bar, the content on a rounded plate that the renderer draws.
    case popover
  }

  /// Why there is no picture. A picture that shows nothing or cuts its content off counts as none.
  public enum SnapshotError: Error, Equatable, CustomStringConvertible {
    case noImage
    case singleColor
    case tooWide(content: CGFloat, window: CGFloat)

    public var description: String {
      switch self {
      case .noImage: "no image: the view has no size or could not be encoded"
      case .singleColor: "single colour: the view drew nothing"
      case .tooWide(let content, let window):
        "too wide: the content needs \(Int(content.rounded(.up))) pt, the window has \(Int(window))"
      }
    }
  }

  /// Draws a SwiftUI view in a real window far off screen and reads it back as a 2x PNG. A window, not `ImageRenderer`,
  /// because only AppKit draws the controls (List, Picker, Toggle, TextField). It needs no Screen Recording permission,
  /// the process reads its own views, and it never takes the focus.
  ///
  /// Call ``settle(for:)``, then ``png()``, then ``close()``. Glass is approximated (see `SnapshotGlass`), and web content
  /// stays blank: it is drawn in another process.
  @MainActor
  public struct SnapshotRenderer {
    nonisolated static let scale: CGFloat = 2
    private static let origin = NSPoint(x: -30000, y: -30000)
    private static let popoverRadius: CGFloat = 14

    private let window: NSWindow
    private let host: NSHostingController<AnyView>
    private let surface: SnapshotSurface
    /// The area below the title bar, which is what a SwiftUI frame sizes.
    private let contentSize: NSSize

    /// - Parameter height: nil makes the window as tall as its content.
    public init(
      _ content: some View, width: CGFloat, height: CGFloat? = nil, surface: SnapshotSurface = .window,
      appearance: SnapshotAppearance = .light, title: String = ""
    ) {
      self.surface = surface
      contentSize = NSSize(width: width, height: height ?? Self.fittingHeight(of: content, width: width))
      host = NSHostingController(rootView: AnyView(content))
      host.sizingOptions = []
      window = OffscreenWindow(
        contentRect: NSRect(origin: Self.origin, size: contentSize),
        styleMask: surface == .popover ? [.borderless] : [.titled, .closable, .miniaturizable, .resizable],
        backing: .buffered, defer: false)
      window.isReleasedWhenClosed = false
      window.appearance = NSAppearance(named: appearance == .dark ? .darkAqua : .aqua)
      window.title = title
      window.contentViewController = host
      window.setContentSize(contentSize)
      window.setFrameOrigin(Self.origin)
      if surface == .popover {
        window.isOpaque = false
        window.backgroundColor = .clear
      }
    }

    /// Gives SwiftUI time to lay out and to run `.task` and `onAppear`.
    public func settle(for duration: Duration = .milliseconds(500)) async {
      window.orderFrontRegardless()
      // Tells the views they are in the key window, which only the window server could make real.
      window.becomeKey()
      window.becomeMain()
      try? await Task.sleep(for: duration)
      if growForToolbar() { try? await Task.sleep(for: .milliseconds(100)) }
    }

    public func png() throws -> Data {
      let needed = host.sizeThatFits(in: contentSize).width
      guard needed <= contentSize.width + 0.5 else {
        throw SnapshotError.tooWide(content: needed, window: contentSize.width)
      }
      guard let content = window.contentView else { throw SnapshotError.noImage }
      content.layoutSubtreeIfNeeded()
      let glass = SnapshotGlass(window: window)
      guard let drawn = glass.bitmap(of: content) else { throw SnapshotError.noImage }
      guard !drawn.isSingleColor(in: contentPixels(of: drawn, in: content)) else { throw SnapshotError.singleColor }

      let picture: NSBitmapImageRep?
      switch surface {
      case .popover: picture = onPlate(drawn, size: content.bounds.size)
      // The frame view holds the title bar and the toolbar.
      case .window: picture = glass.bitmap(of: content.superview ?? content)
      }
      guard let data = picture?.representation(using: .png, properties: [:]) else { throw SnapshotError.noImage }
      return data
    }

    public func close() {
      window.contentViewController = nil
      window.close()
    }

    /// The ideal height at this width, so text wraps and a scroll view shows all it holds.
    private static func fittingHeight(of content: some View, width: CGFloat) -> CGFloat {
      let sized = content.frame(width: width).fixedSize(horizontal: false, vertical: true)
      return NSHostingView(rootView: sized).fittingSize.height.rounded(.up)
    }

    /// A toolbar makes the title bar taller after the window was sized, which squeezes the content: the window grows until
    /// the content has the size that was asked for.
    private func growForToolbar() -> Bool {
      let missing = contentSize.height - window.contentLayoutRect.height
      guard surface == .window, abs(missing) > 0.5 else { return false }
      var frame = window.frame
      frame.size.height += missing
      window.setFrame(frame, display: true)
      return true
    }

    /// The part below the title bar, in pixels from the top: the bar is never empty, so it must not count as content.
    private func contentPixels(of bitmap: NSBitmapImageRep, in content: NSView) -> Range<Int> {
      let covered = max(0, content.bounds.height - window.contentLayoutRect.height)
      return min(bitmap.pixelsHigh, Int((covered * Self.scale).rounded(.up)))..<bitmap.pixelsHigh
    }

    private func onPlate(_ content: NSBitmapImageRep, size: NSSize) -> NSBitmapImageRep? {
      guard let image = content.cgImage, let plate = NSBitmapImageRep.empty(size: size) else { return nil }
      let bounds = NSRect(origin: .zero, size: size)
      plate.draw(in: window.effectiveAppearance) { context in
        NSBezierPath(roundedRect: bounds, xRadius: Self.popoverRadius, yRadius: Self.popoverRadius).addClip()
        NSColor.windowBackgroundColor.setFill()
        bounds.fill()
        context.draw(image, in: bounds)
      }
      return plate
    }
  }

  extension NSBitmapImageRep {
    /// A transparent 2x bitmap, four 8-bit samples a pixel, RGBA.
    static func empty(size: NSSize) -> NSBitmapImageRep? {
      let width = Int(size.width * SnapshotRenderer.scale)
      let height = Int(size.height * SnapshotRenderer.scale)
      guard width > 0, height > 0 else { return nil }
      let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
      bitmap?.size = size
      return bitmap
    }

    @MainActor
    func draw(in appearance: NSAppearance, _ body: (CGContext) -> Void) {
      guard let context = NSGraphicsContext(bitmapImageRep: self) else { return }
      NSGraphicsContext.saveGraphicsState()
      defer { NSGraphicsContext.restoreGraphicsState() }
      NSGraphicsContext.current = context
      appearance.performAsCurrentDrawingAppearance { body(context.cgContext) }
    }

    /// Whether every pixel of these rows equals the first one: a picture of nothing.
    func isSingleColor(in rows: Range<Int>) -> Bool {
      guard let data = bitmapData, let top = rows.first else { return true }
      let first = data + top * bytesPerRow
      return rows.allSatisfy { row in
        let line = data + row * bytesPerRow
        return (0..<pixelsWide * 4).allSatisfy { line[$0] == first[$0 % 4] }
      }
    }
  }
#endif
