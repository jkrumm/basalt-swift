/// Opens the find of the ``DocumentText`` it is given to, for a menu item or a toolbar button of the app: the system's find
/// bar, on a Mac in the scroll view around the text, its own or the caller's. Keep it in `@State` and give one to one text.
/// Before the text is on screen, `open()` does nothing.
@MainActor
public final class DocumentFind {
  weak var textView: DocumentTextView?

  public init() {}

  public func open() {
    textView?.openFind()
  }
}
