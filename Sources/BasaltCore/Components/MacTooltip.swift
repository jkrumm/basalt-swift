#if os(macOS)
  import AppKit
  import SwiftUI

  /// What a Mac control's tooltip says: a title, one sentence, the key that does the same, and, while the control is
  /// disabled, why. The same text is the control's accessibility hint, so the tooltip and VoiceOver never drift apart.
  public struct MacTooltip: Equatable, Sendable {
    public let title: String
    public let sentence: String
    /// The key as it is typed ("⌘N"); nil when the control has none.
    public var shortcut: String?
    /// Set while the control is disabled: it replaces the sentence, because "what it does" is not what the reader needs
    /// then.
    public var disabledBecause: String?

    /// The strings are shown as they are: an app passes them translated.
    public init(_ title: String, _ sentence: String, shortcut: String? = nil, disabledBecause: String? = nil) {
      self.title = title
      self.sentence = sentence
      self.shortcut = shortcut
      self.disabledBecause = disabledBecause
    }

    /// The line under the title.
    var explanation: String { disabledBecause ?? sentence }

    /// What VoiceOver reads after the label: the line under the title, and the key, which the keycap hides from it.
    var accessibilityHint: String {
      guard let shortcut else { return explanation }
      return explanation.isEmpty ? shortcut : "\(explanation) (\(shortcut))"
    }
  }

  /// The tooltip's face: the title in semibold, the sentence under it, the key as a keycap at the right. At most 260 pt
  /// wide; a longer sentence wraps. `macTooltip(_:)` shows it; use the view itself only to draw it in place, as in a
  /// gallery or a picture.
  public struct MacTooltipView: View {
    static let maxWidth: CGFloat = 260
    private let tooltip: MacTooltip

    public init(_ tooltip: MacTooltip) {
      self.tooltip = tooltip
    }

    public var body: some View {
      CappedWidth(cap: Self.maxWidth) { face }
        .background(Theme.Surface.elevated, in: .rect(cornerRadius: Theme.Radius.control))
        .overlay {
          RoundedRectangle(cornerRadius: Theme.Radius.control).strokeBorder(Theme.Surface.border, lineWidth: 0.5)
        }
    }

    private var face: some View {
      HStack(alignment: .top, spacing: Theme.Spacing.sm) {
        VStack(alignment: .leading, spacing: Theme.Spacing.hair) {
          Text(verbatim: tooltip.title)
            .macFont(.body, weight: .semibold)
            .foregroundStyle(Theme.Ink.primary)
          if !tooltip.explanation.isEmpty {
            Text(verbatim: tooltip.explanation)
              .macFont(.caption)
              .foregroundStyle(Theme.Ink.secondary)
          }
        }
        .fixedSize(horizontal: false, vertical: true)
        if let shortcut = tooltip.shortcut {
          Text(verbatim: shortcut)
            .macFont(.caption, weight: .medium)
            .foregroundStyle(Theme.Ink.secondary)
            .padding(.horizontal, Theme.Spacing.snug)
            .padding(.vertical, Theme.Spacing.hair)
            .background(Theme.Surface.subtle, in: .rect(cornerRadius: Theme.Radius.fine))
            .overlay {
              RoundedRectangle(cornerRadius: Theme.Radius.fine).strokeBorder(Theme.Surface.border, lineWidth: 0.5)
            }
            .fixedSize()
            .accessibilityHidden(true)
        }
      }
      .padding(.horizontal, Theme.Spacing.md)
      .padding(.vertical, Theme.Spacing.sm)
    }
  }

  /// Its one view at its own width, up to the cap, where it wraps. `frame(maxWidth:)` would take the cap for every text.
  private struct CappedWidth: Layout {
    let cap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
      guard let content = subviews.first else { return .zero }
      let width = min(content.sizeThatFits(.unspecified).width, cap)
      return CGSize(width: width, height: content.sizeThatFits(ProposedViewSize(width: width, height: nil)).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
      subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
  }

  /// Where a control is on screen: a transparent view behind it, read when its tooltip is about to show.
  @MainActor final class MacTooltipProbe {
    weak var view: NSView?
    /// The control's `macTextScale`: the tooltip's panel has an environment of its own.
    var textScale: CGFloat = 1

    func anchor() -> MacTooltipAnchor? {
      guard let view, let window = view.window else { return nil }
      return MacTooltipAnchor(
        rect: window.convertToScreen(view.convert(view.bounds, to: nil)), window: window, textScale: textScale)
    }
  }

  private struct MacTooltipProbeView: NSViewRepresentable {
    let probe: MacTooltipProbe

    func makeNSView(context: Context) -> NSView {
      let view = ProbeView()
      probe.view = view
      probe.textScale = context.environment.macTextScale
      return view
    }

    func updateNSView(_ view: NSView, context: Context) {
      probe.view = view
      probe.textScale = context.environment.macTextScale
    }

    private final class ProbeView: NSView {
      override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
  }

  private struct MacTooltipModifier: ViewModifier {
    let tooltip: MacTooltip?
    @State private var id = UUID()
    @State private var probe = MacTooltipProbe()
    @FocusState private var focused: Bool

    private var target: MacTooltipCoordinator.Target? {
      tooltip.map { MacTooltipCoordinator.Target(tooltip: $0, anchor: { [probe] in probe.anchor() }) }
    }

    func body(content: Content) -> some View {
      let coordinator = MacTooltipCoordinator.shared
      content
        .background(MacTooltipProbeView(probe: probe))
        .focused($focused)
        .onHover { inside in
          guard let target else { return }
          coordinator.pointer(id, inside: inside, target: target)
        }
        .onChange(of: focused) {
          guard let target else { return }
          coordinator.focus(id, focused: focused, target: target)
        }
        .onChange(of: tooltip) {
          guard let target else {
            coordinator.leave(id)
            return
          }
          coordinator.refresh(id, target: target)
        }
        .onDisappear { coordinator.leave(id) }
        .accessibilityHint(Text(verbatim: tooltip?.accessibilityHint ?? ""), isEnabled: tooltip != nil)
    }
  }

  extension View {
    /// The basalt tooltip of a Mac control, for every button that shows only an icon. It replaces `.help`, never both,
    /// and its sentence (with the key) is the accessibility hint; the label stays the control's own. Put it after
    /// `.disabled`, so a disabled control still says why. A nil tooltip shows nothing.
    public func macTooltip(_ tooltip: MacTooltip?) -> some View { modifier(MacTooltipModifier(tooltip: tooltip)) }
  }
#endif
