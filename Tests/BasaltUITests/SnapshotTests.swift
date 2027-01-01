#if os(macOS)
  import BasaltUI
  import SwiftUI
  import Testing

  @testable import BasaltUITesting

  /// The pictures stay in `.build/snapshots` to be looked at.
  @MainActor
  struct SnapshotTests {
    private static let directory = URL(filePath: #filePath).deletingLastPathComponent()
      .appending(path: "../../.build/snapshots", directoryHint: .isDirectory).standardizedFileURL

    /// Draws the view, keeps the picture under `name` and gives its pixels.
    private func picture(
      _ name: String, _ view: some View, width: CGFloat = 400, height: CGFloat? = nil,
      surface: SnapshotSurface = .window, appearance: SnapshotAppearance = .light
    ) async throws -> Pixels {
      let renderer = SnapshotRenderer(
        view, width: width, height: height, surface: surface, appearance: appearance, title: name)
      defer { renderer.close() }
      await renderer.settle()
      let data = try renderer.png()
      try FileManager.default.createDirectory(at: Self.directory, withIntermediateDirectories: true)
      try data.write(to: Self.directory.appending(path: "\(name)-\(appearance.rawValue).png"))
      return Pixels(bitmap: try #require(NSBitmapImageRep(data: data)))
    }

    private var form: some View {
      VStack(alignment: .leading, spacing: Theme.Spacing.md) {
        Text("A sentence that is long enough to need a second line in the smallest window.")
        Button("Prominent") {}.buttonStyle(.borderedProminent).tint(.red)
        Button("Glass") {}.themeGlassButton()
        Toggle("Switch", isOn: .constant(true)).toggleStyle(.switch)
      }
      .padding(Theme.Spacing.lg)
    }

    private var sidebar: some View {
      NavigationSplitView {
        List(selection: .constant(1)) {
          Label("Inbox", systemImage: "tray").tag(1)
          Label("Sent", systemImage: "paperplane").tag(2)
        }
        .navigationSplitViewColumnWidth(180)
      } detail: {
        Color.clear.toolbar { Button("Add", systemImage: "plus") {} }
      }
    }

    @Test("Content wider than its window is an error that names both widths")
    func tooWide() async throws {
      let error = await #expect(throws: SnapshotError.self) {
        try await picture("too-wide", Text("Wide").frame(width: 600, height: 40))
      }
      #expect(error == .tooWide(content: 600, window: 400))
      #expect(error?.description.contains("too wide") == true)
    }

    @Test("A view that draws nothing is an error", arguments: [SnapshotSurface.window, .popover])
    func empty(surface: SnapshotSurface) async throws {
      let error = await #expect(throws: SnapshotError.self) {
        try await picture("empty", Color.clear, height: 100, surface: surface)
      }
      #expect(error == .singleColor)
      #expect(error?.description.contains("single colour") == true)
    }

    @Test("A prominent button has its active color, and the app stays in the background")
    func prominentButton() async throws {
      let button = Button("Save") {}.buttonStyle(.borderedProminent).tint(.red).padding()
      let pixels = try await picture("button", button, surface: .popover)
      #expect(pixels.contains { $0.red - max($0.green, $0.blue) > 0.4 })
      #expect(!NSApplication.shared.isActive)
    }

    @Test("Light and dark differ", arguments: [SnapshotSurface.window, .popover])
    func appearances(surface: SnapshotSurface) async throws {
      let name = surface == .window ? "form" : "popover"
      let light = try await picture(name, form, surface: surface)
      let dark = try await picture(name, form, surface: surface, appearance: .dark)
      #expect(light.brightness > 0.8)
      #expect(dark.brightness < 0.3)
    }

    @Test("A sidebar's labels stand out from its panel", arguments: SnapshotAppearance.allCases)
    func sidebarLabels(appearance: SnapshotAppearance) async throws {
      let pixels = try await picture("sidebar", sidebar, width: 640, height: 300, appearance: appearance)
      // The title bar has text and buttons of its own; symbols and texts have one half of the rows each.
      let rows = pixels.bitmap.pixelsHigh - 560..<pixels.bitmap.pixelsHigh
      for columns in [40..<100, 100..<300] {
        #expect(pixels.contains(columns: columns, rows: rows) { appearance == .dark ? $0.isLight : $0.isDark })
      }
    }

    @Test("A label on glass is readable in dark mode")
    func glassLabel() async throws {
      let label = Text("On glass").padding().themeGlass().padding()
      let pixels = try await picture("glass", label, surface: .popover, appearance: .dark)
      #expect(pixels.contains(where: \.isLight))
    }

    @Test("A glass button leaves the rest of its view in the picture")
    func besideGlassButton() async throws {
      let view = HStack {
        Color.red.frame(width: 40, height: 40)
        Button("Glass") {}.themeGlassButton()
      }
      let pixels = try await picture("beside-glass", view, height: 80)
      #expect(pixels.contains { $0.red - max($0.green, $0.blue) > 0.4 })
    }

    // A popover has no title bar, whose own text would pass for the label. A label drawn without its color is black for a
    // text and white for a symbol in light mode, so both are drawn.
    @Test("An unstyled glass button's label is readable", arguments: SnapshotAppearance.allCases)
    func glassButtonLabel(appearance: SnapshotAppearance) async throws {
      let labels = [
        ("glass-button", AnyView(Button("Glass") {})),
        ("glass-button-symbol", AnyView(Button("Add", systemImage: "plus") {}.labelStyle(.iconOnly))),
      ]
      for (name, button) in labels {
        let pixels = try await picture(
          name, button.themeGlassButton().padding(), height: 80, surface: .popover, appearance: appearance)
        #expect(pixels.contains { appearance == .dark ? $0.isLight : $0.isDark }, "\(name)")
      }
    }

    @Test("Without a height the window is as tall as its content")
    func contentHeight() async throws {
      let text = Text(String(repeating: "Some words that wrap. ", count: 12))
      let wide = try await picture("wrap-wide", text, width: 600, surface: .popover)
      let narrow = try await picture("wrap-narrow", text, width: 200, surface: .popover)
      #expect(narrow.bitmap.pixelsWide == 400)
      #expect(narrow.bitmap.pixelsHigh > wide.bitmap.pixelsHigh * 2)
    }

    @Test("Each variant is drawn at both widths in both appearances, and a failed one leaves no file")
    func variants() async throws {
      let directory = Self.directory.appending(path: "variants", directoryHint: .isDirectory)
      try? FileManager.default.removeItem(at: directory)
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try Data().write(to: directory.appending(path: "wide-300-light.png"))
      let failures = await SnapshotVariants([
        SnapshotVariant("form", width: 480, smallestWidth: 300) { form },
        SnapshotVariant("wide", width: 400, smallestWidth: 300) { Text("Wide").frame(width: 350) },
      ]).write(to: directory)
      #expect(failures == 2)
      let files = try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
      #expect(
        files == [
          "form-300-dark.png", "form-300-light.png", "form-480-dark.png", "form-480-light.png",
          "wide-400-dark.png", "wide-400-light.png",
        ])
    }

    @Test("The flag names the folder")
    func flag() {
      #expect(SnapshotCommand.directory(in: ["App", "--ui-snapshot", "/tmp/out"])?.path == "/tmp/out")
      #expect(SnapshotCommand.directory(in: ["App", "--ui-snapshot"]) == nil)
      #expect(SnapshotCommand.directory(in: ["App", "--ui-snapshot", "--other"]) == nil)
      #expect(!SnapshotCommand.run(arguments: ["App", "--other"]) { _ in 0 })
    }
  }

  @MainActor
  private struct Pixels {
    let bitmap: NSBitmapImageRep

    struct Pixel {
      let red, green, blue: Double

      var isLight: Bool { min(red, green, blue) > 0.75 }
      var isDark: Bool { max(red, green, blue) < 0.25 }
    }

    private func pixel(_ column: Int, _ row: Int) -> Pixel? {
      guard let color = bitmap.colorAt(x: column, y: row)?.usingColorSpace(.sRGB), color.alphaComponent > 0.9
      else { return nil }
      return Pixel(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent)
    }

    /// Whether an opaque pixel in these columns and rows, counted from the top left, passes the test.
    func contains(columns: Range<Int>? = nil, rows: Range<Int>? = nil, where test: (Pixel) -> Bool) -> Bool {
      (rows ?? 0..<bitmap.pixelsHigh).contains { row in
        (columns ?? 0..<bitmap.pixelsWide).contains { pixel($0, row).map(test) ?? false }
      }
    }

    /// The mean brightness of a grid of opaque pixels.
    var brightness: Double {
      let samples = stride(from: 0, to: bitmap.pixelsHigh, by: 8).flatMap { row in
        stride(from: 0, to: bitmap.pixelsWide, by: 8).compactMap { pixel($0, row) }
      }
      return samples.reduce(0) { $0 + ($1.red + $1.green + $1.blue) / 3 } / Double(max(samples.count, 1))
    }
  }
#endif
