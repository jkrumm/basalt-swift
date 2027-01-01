import SwiftUI
import Testing

@testable import BasaltCore
@testable import BasaltUI

#if os(macOS)
  @MainActor
  struct SharedComponentTests {
    nonisolated private static let densities = [BasaltDensity.desktop, .touch]

    private func size(_ view: some View, _ density: BasaltDensity, width: CGFloat? = nil) -> CGSize {
      NSHostingView(rootView: view.frame(width: width).environment(\.basaltDensity, density)).fittingSize
    }

    private func picture() throws -> CGImage {
      let renderer = ImageRenderer(content: Color.red.frame(width: 40, height: 30))
      return try #require(renderer.cgImage)
    }

    private func notes(_ rows: Int) -> [WhatsNewSection] {
      [WhatsNewSection(kind: "Added", rows: (0..<rows).map { WhatsNewRow(text: "Change \($0)", version: "1.0") })]
    }

    @Test("Every component takes room at both densities", arguments: densities)
    func drawn(density: BasaltDensity) throws {
      let release = WhatsNewRelease(version: "1.0", dateText: "Today", title: "First", sections: notes(1))
      let views: [(String, AnyView)] = [
        ("PrimaryButtonStyle", AnyView(Button("Send") {}.buttonStyle(.primary))),
        (
          "FilterChip",
          AnyView(FilterChip(title: "Open", systemImage: "star", dot: .red, isOn: true, size: .compact) {})
        ),
        ("ToastBanner", AnyView(ToastBanner(message: "Deleted", actionTitle: "Undo") {})),
        ("DetailCard", AnyView(Text("Body").detailCard())),
        ("DetailSectionLabel", AnyView(DetailSectionLabel("Steps", trailing: "3"))),
        ("ChipFlowLayout", AnyView(ChipFlowLayout { LabelChip(label: "Issue") })),
        ("CopyButton", AnyView(CopyButton(title: "Copy", copiedTitle: "Copied", isCopied: false) {})),
        ("ComposerField", AnyView(ComposerField(text: .constant(""), placeholder: "Write").frame(width: 200))),
        ("FloatingBarBackdrop", AnyView(Text("Bar").floatingBarBackdrop(edge: .bottom))),
        ("ElapsedTimerText", AnyView(ElapsedTimerText(start: .now, frozenAt: .now))),
        ("WhatsNewView", AnyView(WhatsNewView(sections: notes(2)) {})),
        ("WhatsNewHistoryView", AnyView(WhatsNewHistoryView(releases: [release]).frame(width: 300, height: 300))),
        ("LabelChip", AnyView(LabelChip(label: "Issue"))),
        ("StatTile", AnyView(StatTile(title: "Orders", value: "38", caption: "+27 %"))),
        (
          "ZoomableImageView",
          AnyView(ZoomableImageView(image: try picture(), title: "Diagram") {}.frame(width: 300, height: 300))
        ),
      ]
      for (name, view) in views {
        let fitting = size(view, density)
        #expect(fitting.width > 0, "\(name) has no width")
        #expect(fitting.height > 0, "\(name) has no height")
      }
    }

    @Test("A control is smaller at .desktop than at .touch")
    func smallerOnDesktop() {
      let chip = FilterChip(title: "Open", isOn: false, size: .regular) {}
      #expect(size(chip, .desktop).height < size(chip, .touch).height)
      let button = Button("Send") {}.buttonStyle(.primary)
      #expect(size(button, .desktop).height < size(button, .touch).height)
      let tile = StatTile(title: "Orders", value: "38")
      #expect(size(tile, .desktop, width: 200).height < size(tile, .touch, width: 200).height)
    }

    @Test("A touch control answers over the tap target", arguments: [FilterChip.Size.compact, .regular])
    func tapTarget(chipSize: FilterChip.Size) {
      let chip = FilterChip(title: "Open", isOn: false, size: chipSize) {}
      #expect(size(chip, .touch).height >= Theme.Spacing.tapTarget)
    }

    @Test("Chips wrap onto the next line when the row is full", arguments: densities)
    func wraps(density: BasaltDensity) {
      let flow = ChipFlowLayout {
        ForEach(0..<6, id: \.self) { LabelChip(label: "Chip number \($0)") }
      }
      #expect(size(flow, density, width: 200).height > size(flow, density, width: 2000).height)
    }

    @Test("A disabled primary button is a panel, not a washed-out accent")
    func disabledButton() throws {
      // Both sides are read from a bitmap, so the two go through the same color conversion.
      func center(_ view: some View) throws -> NSColor {
        let image = try #require(ImageRenderer(content: view.environment(\.colorScheme, .light)).cgImage)
        let bitmap = NSBitmapImageRep(cgImage: image)
        return try #require(bitmap.colorAt(x: image.width / 2, y: image.height / 2)?.usingColorSpace(.sRGB))
      }
      func button(isEnabled: Bool) -> some View {
        Button {
        } label: {
          Color.clear.frame(width: 80, height: 10)
        }
        .buttonStyle(.primary)
        .disabled(!isEnabled)
        .environment(\.basaltDensity, .desktop)
      }
      let swatch = { (color: Color) in color.frame(width: 80, height: 20) }
      #expect(try center(button(isEnabled: true)) == center(swatch(Theme.Accent.fill)))
      #expect(try center(button(isEnabled: false)) == center(swatch(Theme.Surface.elevated)))
    }

    @Test("A label taller than the control keeps off the capsule's edge", arguments: densities)
    func tallLabel(density: BasaltDensity) {
      let button = Button {
      } label: {
        Color.clear.frame(width: 80, height: 60)
      }
      .buttonStyle(.primary)
      #expect(size(button, density).height == 60 + 2 * Theme.Spacing.xs)
    }

    @Test("A flush card adds no insets", arguments: densities)
    func flushCard(density: BasaltDensity) {
      let body = Color.clear.frame(width: 100, height: 40)
      #expect(size(body.detailCard(.flush), density).height == 40)
      #expect(size(body.detailCard(), density).height > 40)
    }

    @Test("A tile without a caption keeps the height of one with it", arguments: densities)
    func tileCaption(density: BasaltDensity) {
      let without = size(StatTile(title: "Orders", value: "38"), density, width: 160)
      let with = size(StatTile(title: "Orders", value: "38", caption: "+27 %"), density, width: 160)
      #expect(without.height == with.height)
    }

    @Test("The copied button takes its confirmation title", arguments: densities)
    func copied(density: BasaltDensity) {
      let idle = CopyButton(title: "Copy", copiedTitle: "Copied to the clipboard", isCopied: false) {}
      let done = CopyButton(title: "Copy", copiedTitle: "Copied to the clipboard", isCopied: true) {}
      #expect(size(done, density).width > size(idle, density).width)
    }

    @Test("More changes make the What's new list taller, and its rows are told apart by version")
    func whatsNew() {
      let history = { (rows: Int) in
        WhatsNewRelease(version: "1.0", dateText: nil, title: nil, sections: notes(rows))
      }
      #expect(history(1).sections != history(3).sections)
      #expect(WhatsNewRow(text: "Same", version: "1.0").id != WhatsNewRow(text: "Same", version: "1.1").id)
    }
  }

  /// The animation a change runs with below `basaltAnimation` and inside `withBasaltAnimation`.
  @MainActor
  struct ReducedMotionTests {
    private final class Seen {
      var animations: [Animation] = []
    }

    private struct Probe: View {
      let value: Int
      let seen: Seen

      var body: some View {
        Text(verbatim: "\(value)")
          .transaction { if let animation = $0.animation { seen.animations.append(animation) } }
      }
    }

    private func animations(reduceMotion: Bool) -> [Animation] {
      let seen = Seen()
      func view(_ value: Int) -> some View {
        Probe(value: value, seen: seen)
          .basaltAnimation(Theme.Motion.selection, value: value)
          .environment(\._accessibilityReduceMotion, reduceMotion)
      }
      let host = NSHostingView(rootView: view(0))
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 100, height: 40), styleMask: [.borderless], backing: .buffered,
        defer: false)
      window.contentView = host
      host.layoutSubtreeIfNeeded()
      host.rootView = view(1)
      host.layoutSubtreeIfNeeded()
      RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05))
      return seen.animations
    }

    @Observable
    final class Model {
      var value = 0
    }

    private struct Observed: View {
      let model: Model
      let seen: Seen

      var body: some View {
        Probe(value: model.value, seen: seen)
      }
    }

    private func actionAnimations(_ animation: Animation?, reduceMotion: Bool) -> [Animation] {
      let seen = Seen()
      let model = Model()
      let host = NSHostingView(rootView: Observed(model: model, seen: seen))
      let window = NSWindow(
        contentRect: NSRect(x: 0, y: 0, width: 100, height: 40), styleMask: [.borderless], backing: .buffered,
        defer: false)
      window.contentView = host
      host.layoutSubtreeIfNeeded()
      let system = Theme.Motion.systemReducesMotion
      defer { Theme.Motion.systemReducesMotion = system }
      Theme.Motion.systemReducesMotion = { reduceMotion }
      withBasaltAnimation(animation) { model.value = 1 }
      host.layoutSubtreeIfNeeded()
      RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05))
      return seen.animations
    }

    @Test("withBasaltAnimation passes no animation under Reduce Motion, or when given none")
    func stillAction() {
      #expect(actionAnimations(Theme.Motion.selection, reduceMotion: false).contains(Theme.Motion.selection))
      #expect(actionAnimations(Theme.Motion.selection, reduceMotion: true).isEmpty)
      #expect(actionAnimations(nil, reduceMotion: false).isEmpty)
    }

    @Test("Nothing animates under Reduce Motion")
    func still() {
      #expect(animations(reduceMotion: false).contains(Theme.Motion.selection))
      #expect(animations(reduceMotion: true).isEmpty)
    }
  }
#endif
