import BasaltUI
import SwiftUI
import __NAME__Kit

/// The menu bar item's popover: the newest items and the way into the app.
public struct PopoverView: View {
  private let model: ItemsModel
  private let open: (AppWindow) -> Void
  private let quit: () -> Void
  @Environment(\.dismiss) private var dismiss

  public init(model: ItemsModel, open: @escaping (AppWindow) -> Void, quit: @escaping () -> Void) {
    self.model = model
    self.open = open
    self.quit = quit
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
      DetailSectionLabel("Newest")
      if case .failed(let reason) = model.phase {
        StatusLabel(.bad, reason)
      } else if model.items.isEmpty {
        Text("No items yet").foregroundStyle(Theme.Ink.muted)
      }
      ForEach(model.items.suffix(5).reversed()) { item in
        Button {
          model.select(item.id)
          show(.main)
        } label: {
          Text(item.title.isEmpty ? "Untitled" : item.title)
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: Theme.Spacing.xl, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
      }
      Divider()
      HStack {
        Button("Open __NAME__") { show(.main) }.buttonStyle(.primary)
        Spacer()
        // __IF_GALLERY__
        Button("Gallery", systemImage: "square.grid.2x2") { show(.gallery) }
        // __END__
        Button("Settings", systemImage: "gearshape") { show(.settings) }
        Button("Quit", systemImage: "power", action: quit)
      }
      .labelStyle(.iconOnly)
    }
    .macFont(.body)
    .padding(Theme.Spacing.md)
    .frame(width: 280)
  }

  private func show(_ window: AppWindow) {
    dismiss()
    open(window)
  }
}
