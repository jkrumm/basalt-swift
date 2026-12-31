import SwiftUI

/// The text view of a ``DocumentText``. The platforms differ in the view they make and in how they measure it; the text and
/// when it is replaced are the same.
struct DocumentTextRepresentable {
  let blocks: [DocumentBlock]
  let textScale: Double
  let scrolls: Bool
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
      view.usesFindPanel = true
      view.addMeasurer()
      context.coordinator.textView = view
      guard scrolls else {
        // SwiftUI sets the frame.
        view.isVerticallyResizable = false
        return view
      }

      view.usesFindBar = true
      view.isIncrementalSearchingEnabled = true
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
      context.coordinator.textView?.show(typeset(in: context.environment))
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
      guard window?.firstResponder === self, event.charactersIgnoringModifiers?.lowercased() == "f",
        event.modifierFlags.intersection([.command, .shift, .option, .control]) == .command
      else { return super.performKeyEquivalent(with: event) }
      let sender = NSMenuItem()
      sender.tag = NSTextFinder.Action.showFindInterface.rawValue
      performTextFinderAction(sender)
      return true
    }
  }
#endif
