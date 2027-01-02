import BasaltUI
import CoreGraphics
import SwiftUI

/// One component of BasaltUI, named after its type or its view modifier.
public struct GalleryEntry: Identifiable {
  public let id: String
  let view: AnyView

  @MainActor
  init(_ id: String, @ViewBuilder view: () -> some View) {
    self.id = id
    self.view = AnyView(view())
  }
}

/// Every component of BasaltUI. basalt-swift's checks fail when one is missing here.
@MainActor
public enum Gallery {
  public static var entries: [GalleryEntry] {
    controls + containers + content + screens
  }

  private static var controls: [GalleryEntry] {
    [
      GalleryEntry("PrimaryButtonStyle") {
        HStack {
          Button("Send") {}.buttonStyle(.primary)
          Button("Disabled") {}.buttonStyle(.primary).disabled(true)
        }
      },
      GalleryEntry("FilterChip") {
        HStack {
          FilterChip(title: "Open", systemImage: "tray", isOn: true, size: .regular) {}
          FilterChip(title: "Done", dot: Theme.Status.good, isOn: false, size: .regular) {}
          FilterChip(title: "Compact", isOn: false, size: .compact) {}
        }
      },
      GalleryEntry("CopyButton") {
        HStack {
          CopyButton(title: "Copy", copiedTitle: "Copied", isCopied: false) {}
          CopyButton(title: "Copy", copiedTitle: "Copied", isCopied: true) {}
        }
      },
      GalleryEntry("ComposerField") {
        ComposerField(text: .constant(""), placeholder: "Write a message").frame(height: 60)
      },
      // __IF_MAC__
      GalleryEntry("macTooltip") {
        HStack {
          Button("New item", systemImage: "square.and.pencil") {}
            .labelStyle(.iconOnly)
            .macTooltip(MacTooltip("New item", "Opens an empty item", shortcut: "⌘N"))
          Button("Delete", systemImage: "trash") {}
            .labelStyle(.iconOnly)
            .disabled(true)
            .macTooltip(MacTooltip("Delete", "Removes the item", disabledBecause: "Select an item first."))
        }
      },
      GalleryEntry("MacTooltipView") {
        MacTooltipView(MacTooltip("Details", "Shows what is known about the item"))
        MacTooltipView(MacTooltip("New item", "Opens an empty item", shortcut: "⌘N"))
        MacTooltipView(MacTooltip("Delete", "Removes the item", disabledBecause: "Select an item first."))
        MacTooltipView(
          MacTooltip(
            "Transkript kopieren",
            "Kopiert das gesamte Transkript, auch jede später angehängte Aufnahme, als Text in die Zwischenablage.",
            shortcut: "⇧⌘C"))
      },
      // __END__
    ]
  }

  private static var containers: [GalleryEntry] {
    [
      GalleryEntry("detailCard") {
        Text("A card with its inset").detailCard()
        Text("A card without one").detailCard(.flush)
      },
      GalleryEntry("DetailSectionLabel") { DetailSectionLabel("Steps", trailing: "3") },
      GalleryEntry("ChipFlowLayout") {
        ChipFlowLayout {
          ForEach(["Design", "Backend", "Research", "Writing", "Travel", "Home"], id: \.self) { LabelChip(label: $0) }
        }
      },
      GalleryEntry("floatingBarBackdrop") {
        ScrollView {
          Text(String(repeating: "Text that scrolls under the bar. ", count: 20))
        }
        .frame(height: 120)
        .safeAreaInset(edge: .bottom) {
          Button("Continue") {}.frame(maxWidth: .infinity).padding(Theme.Spacing.sm)
            .floatingBarBackdrop(edge: .bottom)
        }
      },
      GalleryEntry("ToastBanner") { ToastBanner(message: "Item deleted", actionTitle: "Undo") {} },
    ]
  }

  private static var content: [GalleryEntry] {
    [
      GalleryEntry("StatusLabel") {
        StatusLabel(.good, "Backup finished")
        StatusLabel(.warn, "Backup is two days old")
        StatusLabel(.bad, "Backup failed")
        StatusLabel(.neutral, "Backup is off")
      },
      GalleryEntry("NoticeStrip") {
        NoticeStrip(.bad, "The server is not reachable", dismiss: {}, actions: { Button("Retry") {} })
        NoticeStrip(.warn, "Low on space")
        NoticeStrip(.good, "Everything is up to date")
        NoticeStrip(.neutral, "Paused until tomorrow")
      },
      GalleryEntry("LabelChip") { LabelChip(label: "Issue") },
      GalleryEntry("StatTile") {
        HStack {
          StatTile(title: "Orders", value: "38", caption: "+27 %", captionColor: Theme.Status.good)
          StatTile(title: "Returns", value: "2")
        }
      },
      GalleryEntry("ElapsedTimerText") {
        ElapsedTimerText(start: Date(timeIntervalSince1970: 0), frozenAt: Date(timeIntervalSince1970: 754))
      },
    ]
  }

  private static var screens: [GalleryEntry] {
    let sections = [
      WhatsNewSection(kind: "Added", rows: [WhatsNewRow(text: "Search in the list", version: "1.1")]),
      WhatsNewSection(kind: "Fixed", rows: [WhatsNewRow(text: "The window keeps its size", version: "1.1")]),
    ]
    let release = WhatsNewRelease(version: "1.1", dateText: "Today", title: "Search", sections: sections)
    return [
      GalleryEntry("WhatsNewView") { WhatsNewView(sections: sections) {}.frame(height: 320) },
      GalleryEntry("WhatsNewHistoryView") { WhatsNewHistoryView(releases: [release]).frame(height: 240) },
      GalleryEntry("ZoomableImageView") {
        if let picture { ZoomableImageView(image: picture, title: "Picture") {}.frame(height: 220) }
      },
    ]
  }

  /// Four coloured squares, drawn here so the app needs no picture file.
  private static var picture: CGImage? {
    let side = 80
    let colors = [Theme.Accent.fill, Theme.Status.good, Theme.Status.warn, Theme.Status.bad]
    guard
      let context = CGContext(
        data: nil, width: side * 2, height: side * 2, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    for (index, color) in colors.enumerated() {
      // __IF_MAC__
      context.setFillColor(NSColor(color).cgColor)
      // __IF_IOS__
      context.setFillColor(UIColor(color).cgColor)
      // __END__
      context.fill(CGRect(x: index % 2 * side, y: index / 2 * side, width: side, height: side))
    }
    return context.makeImage()
  }
}

/// A component under its name.
public struct GalleryEntryView: View {
  private let entry: GalleryEntry

  public init(entry: GalleryEntry) {
    self.entry = entry
  }

  public var body: some View {
    VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
      // __IF_MAC__
      Text(entry.id).macFont(.caption).foregroundStyle(Theme.Ink.muted)
      // __IF_IOS__
      Text(entry.id).themeFont(.caption).foregroundStyle(Theme.Ink.muted)
      // __END__
      entry.view
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(Theme.Spacing.lg)
    .background(Theme.Surface.background)
  }
}

// __IF_MAC__
/// The gallery window: the names, and the selected component. One at a time, because some take the focus or the toolbar.
public struct GalleryView: View {
  @State private var selection: GalleryEntry.ID? = Gallery.entries.first?.id

  public init() {}

  public var body: some View {
    NavigationSplitView {
      List(Gallery.entries, selection: $selection) { Text($0.id) }
        .navigationSplitViewColumnWidth(min: 180, ideal: 200)
    } detail: {
      if let entry = Gallery.entries.first(where: { $0.id == selection }) {
        GalleryEntryView(entry: entry).id(entry.id)
          .frame(maxHeight: .infinity, alignment: .top)
          .background(Theme.Surface.background)
      }
    }
  }
}
// __IF_IOS__
/// The names, and each component on a screen of its own, because some take the focus or the toolbar.
public struct GalleryView: View {
  public init() {}

  public var body: some View {
    List(Gallery.entries) { entry in
      NavigationLink(entry.id) {
        ScrollView { GalleryEntryView(entry: entry) }.background(Theme.Surface.background)
      }
      .listRowBackground(Theme.Surface.panel)
    }
    .scrollContentBackground(.hidden)
    .background(Theme.Surface.background)
    .navigationTitle("Gallery")
  }
}
// __END__
