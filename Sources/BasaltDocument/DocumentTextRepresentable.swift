import BasaltCore
import SwiftUI

/// The text view of a ``DocumentText``. The platforms differ in the view they make and in how they measure it; the text and
/// when it is replaced are the same.
struct DocumentTextRepresentable {
  let blocks: [DocumentBlock]
  let textScale: Double
  let scrolls: Bool
  let label: String?
  let find: DocumentFind?
  let takesCommandF: Bool
  let allows: (URL) -> Bool

  @MainActor
  private func typeset(in environment: EnvironmentValues) -> NSAttributedString {
    DocumentTypesetter(
      density: environment.basaltDensity, textScale: textScale, dynamicTypeSize: environment.dynamicTypeSize,
      allows: allows
    ).attributedString(for: blocks)
  }

  /// The size for what SwiftUI offers: the whole width when there is one, else the width of the longest line.
  @MainActor
  private func size(for proposal: ProposedViewSize, measure: (CGFloat) -> CGSize) -> CGSize? {
    // A scroll view takes the height it is offered, and its text's when it may choose.
    if scrolls, proposal.height != nil { return nil }
    guard let width = proposal.width, width.isFinite else { return measure(.greatestFiniteMagnitude) }
    guard width > 0 else { return .zero }
    return CGSize(width: width, height: measure(width).height)
  }
}

#if canImport(UIKit)
  import UIKit

  extension DocumentTextRepresentable: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> DocumentTextView {
      let view = DocumentTextView(usingTextLayoutManager: false)
      view.isEditable = false
      view.isSelectable = true
      view.isScrollEnabled = scrolls
      view.isFindInteractionEnabled = true
      view.backgroundColor = .clear
      view.textContainerInset = .zero
      view.textContainer.lineFragmentPadding = 0
      view.linkTextAttributes = [
        .foregroundColor: DocumentTypesetter.linkColor, .underlineStyle: NSUnderlineStyle.single.rawValue,
      ]
      view.delegate = context.coordinator
      return view
    }

    func updateUIView(_ view: DocumentTextView, context: Context) {
      context.coordinator.openURL = context.environment.openURL
      view.accessibilityLabel = label
      find?.textView = view
      view.show(typeset(in: context.environment))
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: DocumentTextView, context: Context) -> CGSize? {
      size(for: proposal) { width in
        let size = uiView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude))
        return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
      }
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
      var openURL: OpenURLAction?

      func textView(
        _ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction
      ) -> UIAction? {
        guard case .link(let url) = textItem.content else { return defaultAction }
        return UIAction { [weak self] _ in self?.openURL?(url) }
      }

      /// The system's menu opens a link past the environment's `openURL`.
      func textView(
        _ textView: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu: UIMenu
      ) -> UITextItem.MenuConfiguration? {
        nil
      }
    }
  }

  final class DocumentTextView: UITextView {
    private var shown = NSAttributedString()

    /// Replaces the text unless it is the same; the selection stays when only the look changed.
    func show(_ text: NSAttributedString) {
      guard !shown.isEqual(to: text) else { return }
      let selection = shown.string == text.string ? selectedRange : NSRange()
      shown = text
      attributedText = text
      selectedRange = selection
      invalidateIntrinsicContentSize()
    }

    func openFind() {
      findInteraction?.presentFindNavigator(showingReplace: false)
    }

    /// Copies the plain text: the system would add the colours, and light text is lost on a white page.
    override func copy(_ sender: Any?) {
      UIPasteboard.general.string = (text as NSString).substring(with: selectedRange)
    }
  }
#elseif canImport(AppKit)
  import AppKit

  extension DocumentTextRepresentable: NSViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
      let view = DocumentTextView(usingTextLayoutManager: false)
      view.isEditable = false
      view.isSelectable = true
      // Copies plain text: with its colours, light text is lost on a white page.
      view.isRichText = false
      view.drawsBackground = false
      view.textContainerInset = .zero
      view.textContainer?.lineFragmentPadding = 0
      view.linkTextAttributes = [
        .foregroundColor: DocumentTypesetter.linkColor, .underlineStyle: NSUnderlineStyle.single.rawValue,
        .cursor: NSCursor.pointingHand,
      ]
      view.delegate = context.coordinator
      view.addMeasurer()
      context.coordinator.textView = view
      guard scrolls else {
        // SwiftUI sets the frame.
        view.isVerticallyResizable = false
        return view
      }

      view.isVerticallyResizable = true
      view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
      view.autoresizingMask = .width
      let scrollView = NSScrollView()
      scrollView.drawsBackground = false
      scrollView.hasVerticalScroller = true
      scrollView.documentView = view
      return scrollView
    }

    func updateNSView(_ view: NSView, context: Context) {
      context.coordinator.openURL = context.environment.openURL
      guard let textView = context.coordinator.textView else { return }
      textView.setAccessibilityLabel(label)
      textView.takesCommandF = takesCommandF
      find?.textView = textView
      textView.show(typeset(in: context.environment))
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSView, context: Context) -> CGSize? {
      guard let textView = context.coordinator.textView else { return nil }
      return size(for: proposal, measure: textView.textSize(width:))
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
      var openURL: OpenURLAction?
      weak var textView: DocumentTextView?

      func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        if let url = link as? URL { openURL?(url) }
        // Never AppKit's own way to open it.
        return true
      }
    }
  }

  final class DocumentTextView: NSTextView {
    private var shown = NSAttributedString()
    /// Lays the same text out a second time: SwiftUI asks for the height at widths the view does not have, and the drawn
    /// layout must not move for that.
    private let measurer = NSLayoutManager()
    private var measured: [CGFloat: CGSize] = [:]
    var takesCommandF = true
    /// The find bar this view showed and the scroll view it is in, watched until the bar closes.
    private weak var findBar: NSView?
    private weak var findScrollView: NSScrollView?
    private var findBarWatch: NSKeyValueObservation?

    func addMeasurer() {
      let container = NSTextContainer(size: .zero)
      container.lineFragmentPadding = 0
      measurer.addTextContainer(container)
      textStorage?.addLayoutManager(measurer)
    }

    func textSize(width: CGFloat) -> CGSize {
      if let size = measured[width] { return size }
      guard let container = measurer.textContainers.first else { return .zero }
      container.size = CGSize(width: width, height: .greatestFiniteMagnitude)
      measurer.ensureLayout(for: container)
      let used = measurer.usedRect(for: container)
      let size = CGSize(width: used.maxX.rounded(.up), height: used.maxY.rounded(.up))
      measured[width] = size
      return size
    }

    /// Replaces the text unless it is the same; the selection stays when only the look changed.
    func show(_ text: NSAttributedString) {
      guard !shown.isEqual(to: text) else { return }
      let selection = shown.string == text.string ? selectedRanges : [NSValue(range: NSRange())]
      shown = text
      measured = [:]
      textStorage?.setAttributedString(text)
      selectedRanges = selection
      invalidateIntrinsicContentSize()
    }

    /// Cmd-F while the text has the focus: a SwiftUI app has no Find menu unless it adds one.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
      guard takesCommandF, window?.firstResponder === self, event.charactersIgnoringModifiers?.lowercased() == "f",
        event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command
      else { return super.performKeyEquivalent(with: event) }
      openFind()
      return true
    }

    // MARK: Find

    func openFind() {
      let sender = NSMenuItem()
      sender.tag = NSTextFinder.Action.showFindInterface.rawValue
      performTextFinderAction(sender)
    }

    override func performTextFinderAction(_ sender: Any?) {
      preferFindBar()
      super.performTextFinderAction(sender)
      watchFindBar()
    }

    /// What an older Find menu sends.
    override func performFindPanelAction(_ sender: Any?) {
      preferFindBar()
      super.performFindPanelAction(sender)
      watchFindBar()
    }

    /// The bar needs a scroll view around the text, its own or the caller's; without one there is the floating panel.
    private func preferFindBar() {
      let scrolled = enclosingScrollView != nil
      // Never both: with the panel asked for first, the bar does not open.
      usesFindPanel = !scrolled
      usesFindBar = scrolled
      isIncrementalSearchingEnabled = scrolled
    }

    /// AppKit gives the keyboard back only in a scroll view of the text's own: a caller's leaves it with the window.
    private func watchFindBar() {
      guard let scrollView = enclosingScrollView, scrollView.isFindBarVisible, let shown = scrollView.findBarView
      else { return }
      findBar = shown
      findScrollView = scrollView
      findBarWatch = scrollView.observe(\.isFindBarVisible) { [weak self] scrollView, _ in
        MainActor.assumeIsolated { self?.findBarChanged(in: scrollView) }
      }
    }

    private func findBarChanged(in scrollView: NSScrollView) {
      guard !scrollView.isFindBarVisible, let findBar, scrollView.findBarView === findBar, let window else { return }
      findBarWatch = nil
      let holder = window.firstResponder
      // Not when the user is typing elsewhere by now.
      if holder === window || (holder as? NSView)?.isDescendant(of: findBar) == true {
        window.makeFirstResponder(self)
      }
    }

    /// A caller's scroll view outlives the text, and its bar would stay with nothing to search.
    override func viewWillMove(toWindow newWindow: NSWindow?) {
      super.viewWillMove(toWindow: newWindow)
      // Taken from its superview, the text has no enclosing scroll view by now.
      guard newWindow == nil, let findBar, let findScrollView, findScrollView.findBarView === findBar else { return }
      findBarWatch = nil
      findScrollView.isFindBarVisible = false
    }
  }
#endif
