import SwiftUI

/// A capsule toggle for quick filters and filter sheets. The title arrives localized; `dot` is the optional colour dot of
/// a state chip.
public struct FilterChip: View {
  private let title: String
  private let systemImage: String?
  private let dot: Color?
  private let isOn: Bool
  private let size: Size
  private let action: () -> Void
  @Environment(\.basaltDensity) private var density

  /// `compact` is for a quick-filter row and `regular` for a filter sheet. On touch both answer taps over
  /// ``Theme/Spacing/tapTarget``, which is more than they draw.
  public enum Size: Sendable {
    case compact, regular
  }

  public init(
    title: String, systemImage: String? = nil, dot: Color? = nil, isOn: Bool, size: Size,
    action: @escaping () -> Void
  ) {
    self.size = size
    self.title = title
    self.systemImage = systemImage
    self.dot = dot
    self.isOn = isOn
    self.action = action
  }

  public var body: some View {
    Button(action: action) {
      HStack(spacing: Theme.Spacing.xs) {
        if let systemImage {
          Image(systemName: systemImage)
            .accessibilityHidden(true)
        }
        if let dot {
          // The state colour; on the filled chip it is the label colour, which the fill always contrasts with.
          Circle()
            .fill(isOn ? Theme.Accent.onFill : dot)
            .frame(width: Theme.Spacing.sm, height: Theme.Spacing.sm)
            .accessibilityHidden(true)
        }
        Text(verbatim: title)
          .lineLimit(1)
      }
      .densityFont(
        touch: size == .regular ? .subheadline : .footnote, desktop: size == .regular ? .body : .caption,
        weight: .medium
      )
      .foregroundStyle(isOn ? Theme.Accent.onFill : Theme.Ink.secondary)
      .padding(.horizontal, Theme.Spacing.chipInsetHorizontal)
      .frame(minHeight: height)
      .background(isOn ? Theme.Accent.fill : Theme.Surface.subtle, in: .capsule)
      .overlay { Capsule().strokeBorder(Theme.Surface.border, lineWidth: isOn ? 0 : 0.5) }
      .frame(minHeight: density.pick(touch: Theme.Spacing.tapTarget, desktop: nil))
      .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }

  private var height: CGFloat {
    switch size {
    case .compact: density.pick(touch: Theme.Spacing.chipHeight, desktop: Theme.Spacing.controlHeightSmall)
    case .regular: density.pick(touch: Theme.Spacing.chipHeightLarge, desktop: Theme.Spacing.controlHeight)
    }
  }
}
