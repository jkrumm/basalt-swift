import SwiftUI

/// A notice across the full width of a window or screen, with its own actions and an optional way to dismiss it. An empty
/// text draws nothing.
public struct NoticeStrip<Actions: View>: View {
  private let kind: StatusKind
  private let text: String
  private let dismiss: (() -> Void)?
  private let actions: Actions
  @Environment(\.basaltDensity) private var density

  public init(
    _ kind: StatusKind, _ text: String, dismiss: (() -> Void)? = nil, @ViewBuilder actions: () -> Actions
  ) {
    self.kind = kind
    self.text = text
    self.dismiss = dismiss
    self.actions = actions()
  }

  public var body: some View {
    if !text.isEmpty {
      HStack(spacing: Theme.Spacing.sm) {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.snug) {
          Image(systemName: kind.symbol).foregroundStyle(kind.color)
          Text(text)
            .foregroundStyle(Theme.Ink.primary)
            .lineLimit(3)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(kind.spoken(text)))
        .frame(maxWidth: .infinity, alignment: .leading)
        actions
        if let dismiss {
          switch density {
          case .touch: dismissButton(dismiss)
          case .desktop:
            // Laid out as the bare symbol: the hit area reaches past it into the padding and makes nothing taller.
            Image(systemName: "xmark").hidden().accessibilityHidden(true).overlay { dismissButton(dismiss).fixedSize() }
          }
        }
      }
      .font(.system(density.textStyle))
      .padding(.horizontal, Theme.Spacing.md)
      .padding(.vertical, Theme.Spacing.xs)
      .frame(maxWidth: .infinity, minHeight: Theme.Spacing.noticeHeight)
      .background(kind.tint)
    }
  }

  private func dismissButton(_ dismiss: @escaping () -> Void) -> some View {
    let target = density.pick(touch: Theme.Spacing.tapTarget, desktop: Theme.Spacing.pointerTarget)
    return Button(action: dismiss) {
      Label(
        String(localized: "Dismiss", bundle: #bundle, comment: "Button that closes a notice"),
        systemImage: "xmark"
      )
      .labelStyle(.iconOnly)
      .frame(minWidth: target, minHeight: target)
      .contentShape(.rect)
    }
    .buttonStyle(.borderless)
  }
}

extension NoticeStrip where Actions == EmptyView {
  // Disfavoured, so a trailing closure holding one button becomes the actions and not `dismiss`.
  @_disfavoredOverload
  public init(_ kind: StatusKind, _ text: String, dismiss: (() -> Void)? = nil) {
    self.init(kind, text, dismiss: dismiss) { EmptyView() }
  }
}
