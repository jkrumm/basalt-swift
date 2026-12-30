import SwiftUI

/// A transient banner for the result of an action, with an optional trailing action (Undo). Glass is limited
/// to the banner itself.
public struct ToastBanner: View {
  private let message: String
  private let actionTitle: String?
  private let action: (() -> Void)?
  @Environment(\.basaltDensity) private var density

  public init(message: String, actionTitle: String? = nil, action: (() -> Void)? = nil) {
    self.message = message
    self.actionTitle = actionTitle
    self.action = action
  }

  public var body: some View {
    let shape = RoundedRectangle(cornerRadius: Theme.Radius.floating * 2)
    HStack(spacing: Theme.Spacing.md) {
      Text(verbatim: message)
        .densityFont(touch: .footnote, desktop: .body, weight: .medium)
        .foregroundStyle(Theme.Ink.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
      if let actionTitle, let action {
        Button(action: action) {
          Text(verbatim: actionTitle)
            .densityFont(touch: .footnote, desktop: .body, weight: .semibold)
            .foregroundStyle(Theme.Accent.tint)
            .frame(minHeight: controlHeight)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }
    }
    .padding(.horizontal, Theme.Spacing.lg)
    .padding(.vertical, density.pick(touch: Theme.Spacing.xs, desktop: Theme.Spacing.hair))
    .frame(minHeight: controlHeight)
    // Glass alone lets the content behind read through; the solid panel under it keeps the text legible.
    .background(Theme.Surface.panel, in: shape)
    .themeGlass(in: shape)
    .accessibilityElement(children: .contain)
  }

  private var controlHeight: CGFloat {
    density.pick(touch: Theme.Spacing.tapTarget, desktop: Theme.Spacing.controlHeight)
  }
}
