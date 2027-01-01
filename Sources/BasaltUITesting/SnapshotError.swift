import CoreGraphics

/// Why there is no picture. A picture that shows nothing or cuts its content off counts as none.
public enum SnapshotError: Error, Equatable, CustomStringConvertible {
  case noImage
  /// Only on the iPhone: nothing to put the window into.
  case noScene
  case singleColor
  case tooWide(content: CGFloat, window: CGFloat)

  public var description: String {
    switch self {
    case .noImage: "no image: the view has no size or could not be encoded"
    case .noScene: "no window scene: draw in a unit test that an app hosts"
    case .singleColor: "single colour: the view drew nothing"
    case .tooWide(let content, let window):
      "too wide: the content needs \(Int(content.rounded(.up))) pt, the window has \(Int(window))"
    }
  }
}
