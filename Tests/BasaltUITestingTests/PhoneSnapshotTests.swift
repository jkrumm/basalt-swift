#if os(iOS)
  import SwiftUI
  import Testing
  import UIKit

  @testable import BasaltUITesting

  /// Runs in the simulator: `make starter-check PLATFORM=ios` puts this file into the tests of the app it makes.
  @MainActor
  struct PhoneSnapshotTests {
    private func picture(
      _ view: some View, width: CGFloat = 402, height: CGFloat? = nil, appearance: SnapshotAppearance = .light,
      textSize: DynamicTypeSize = .large
    ) async throws -> UIImage {
      let renderer = try await SnapshotRenderer(
        view, width: width, height: height, appearance: appearance, textSize: textSize)
      defer { renderer.close() }
      await renderer.settle()
      return try #require(UIImage(data: renderer.png()))
    }

    private func refusal(of view: some View, height: CGFloat? = nil) async -> SnapshotError? {
      await #expect(throws: SnapshotError.self) { try await picture(view, height: height) }
    }

    @Test("A view wider than the screen is an error that names both widths")
    func tooWide() async {
      let wide = Text("Wide").frame(width: 600, height: 40)
      #expect(await refusal(of: wide) == .tooWide(content: 600, window: 402))
    }

    @Test("It is one inside a screen that takes the width it gets, too")
    func tooWideInside() async {
      let wide = Text("Wide").frame(width: 600, height: 40).background(.red)
      #expect(await refusal(of: NavigationStack { ScrollView { wide } }, height: 874)?.isTooWide == true)
      #expect(await refusal(of: NavigationStack { List { wide } }, height: 874)?.isTooWide == true)
      #expect(await refusal(of: NavigationStack { VStack { wide } }, height: 874)?.isTooWide == true)
    }

    @Test("What scrolls sideways may be wider than the screen")
    func scrollsSideways() async throws {
      let row = ScrollView(.horizontal) {
        HStack { ForEach(0..<20, id: \.self) { Text("Number \($0)").padding().background(.red) } }
      }
      _ = try await picture(NavigationStack { row }, height: 874)
    }

    @Test("A view that draws nothing is an error")
    func empty() async {
      #expect(await refusal(of: Color.clear, height: 100) == .singleColor)
    }

    @Test("Light and dark differ, and system controls and glass are drawn")
    func appearances() async throws {
      let form = VStack {
        Toggle("Switch", isOn: .constant(true)).tint(.red)
        Button("Glass") {}.buttonStyle(.glass)
      }
      .padding().background(Color(uiColor: .systemBackground))
      let light = try await picture(form).pngData()
      let dark = try await picture(form, appearance: .dark).pngData()
      #expect(light != dark)
    }

    @Test("Large text makes a view without a height taller, and a narrow one too")
    func heights() async throws {
      let text = Text(String(repeating: "Some words that wrap. ", count: 12)).font(.body)
      let normal = try await picture(text).size.height
      #expect(try await picture(text, textSize: .accessibility2).size.height > normal * 1.5)
      #expect(try await picture(text, width: 200).size.height > normal * 1.5)
    }

    @Test("Each variant gives four pictures, and a failed one leaves no file")
    func variants() async throws {
      let directory = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
      defer { try? FileManager.default.removeItem(at: directory) }
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try Data().write(to: directory.appending(path: "wide-375-light.png"))
      let failures = await SnapshotVariants([
        SnapshotVariant("text") { Text("Text") },
        SnapshotVariant("wide") { Text("Wide").frame(width: 390) },
      ]).write(to: directory)
      #expect(failures == 1)
      let files = try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
      #expect(
        files == [
          "text-375-light.png", "text-402-dark.png", "text-402-light-large.png", "text-402-light.png",
          "wide-402-dark.png", "wide-402-light-large.png", "wide-402-light.png",
        ])
    }
  }

  extension SnapshotError {
    fileprivate var isTooWide: Bool {
      if case .tooWide = self { true } else { false }
    }
  }
#endif
