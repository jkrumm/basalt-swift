import SwiftUI
import Testing

@testable import BasaltCore
@testable import BasaltUI

/// What the theme draws, read back from the pixels or from the resolved system color.
@MainActor
struct ThemeRenderTests {
  @Test("The light border is translucent")
  func borderIsTranslucent() {
    var environment = EnvironmentValues()
    environment.colorScheme = .light
    let alpha = Theme.Surface.border.resolve(in: environment).opacity
    #expect(alpha > 0)
    #expect(alpha < 1)
  }

  #if os(macOS)
    @Test("A theme color takes the value of the appearance it is drawn in", arguments: [ColorSet.light, .dark])
    func followsAppearance(set: ColorSet) throws {
      let appearance = try #require(NSAppearance(named: set.isDark ? .darkAqua : .aqua))
      var drawn: NSColor?
      appearance.performAsCurrentDrawingAppearance {
        drawn = NSColor(Theme.Surface.background).usingColorSpace(.sRGB)
      }
      let color = try #require(drawn)
      #expect(abs(color.redComponent - set.color(of: BasaltTokens.Surface.canvas).red) < 0.005)
    }

    /// AppKit hands out no high-contrast appearance by name (it answers with the plain one), so the choice of the value
    /// is tested apart from the drawing.
    @Test("Each appearance name picks its own set")
    func appearanceNames() {
      let hairline = BasaltTokens.Line.hairline
      let picked = ColorPair.appearanceNames.map { hairline.resolved(for: $0) }
      #expect(picked == [hairline.light, hairline.dark, hairline.lightContrast, hairline.darkContrast])
      #expect(hairline.resolved(for: nil) == hairline.light)
    }

    @Test("Without system glass the view sits on the panel color inside a hairline")
    func panelStandsInForGlass() throws {
      let view = Color.clear.frame(width: 40, height: 40)
        .modifier(PanelGlass(shape: .rect))
        .environment(\.colorScheme, .light)
      let image = try #require(ImageRenderer(content: view).cgImage)
      let bitmap = NSBitmapImageRep(cgImage: image)
      let center = try #require(bitmap.colorAt(x: 20, y: 20)?.usingColorSpace(.sRGB))
      let edge = try #require(bitmap.colorAt(x: 0, y: 20)?.usingColorSpace(.sRGB))
      #expect(abs(center.redComponent - BasaltTokens.Surface.card.light.red) < 0.01)
      #expect(edge.redComponent < center.redComponent - 0.02)
    }
  #endif

  @Test("Glass keeps the size of what it is put on")
  func glassKeepsSize() throws {
    let view = Color.clear.frame(width: 40, height: 20).themeGlass(in: .rect, tint: .red, isInteractive: true)
    let image = try #require(ImageRenderer(content: view).cgImage)
    #expect(image.width == 40)
    #expect(image.height == 20)
  }
}
