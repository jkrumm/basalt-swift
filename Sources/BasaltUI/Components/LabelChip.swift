import SwiftUI

/// A capsule chip naming the kind of an item, such as Answer or Issue. Glass is limited to the chip itself; the content
/// stays flat.
public struct LabelChip: View {
  private let label: String
  private let systemImage: String
  @Environment(\.basaltDensity) private var density

  public init(label: String, systemImage: String = "tag.fill") {
    self.label = label
    self.systemImage = systemImage
  }

  public var body: some View {
    HStack(spacing: Theme.Spacing.xs) {
      Image(systemName: systemImage)
        .accessibilityHidden(true)
      Text(verbatim: label)
        .lineLimit(1)
    }
    .densityFont(touch: .footnote, desktop: .caption, weight: .medium)
    .foregroundStyle(Theme.Ink.primary)
    .padding(.horizontal, Theme.Spacing.md)
    .padding(.vertical, Theme.Spacing.xs)
    .frame(minHeight: density.pick(touch: Theme.Spacing.chipHeight, desktop: Theme.Spacing.controlHeightSmall))
    .themeGlass(in: .capsule)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      String(
        localized: "Kind: \(label)",
        bundle: #bundle,
        comment: "VoiceOver label of a kind chip. The placeholder is the kind (data)."))
  }
}
