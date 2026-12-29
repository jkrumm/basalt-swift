/// An sRGB color with straight alpha; components are 0...1.
public struct RGBA: Equatable, Sendable {
  public var red: Double
  public var green: Double
  public var blue: Double
  public var alpha: Double

  public init(red: Double, green: Double, blue: Double, alpha: Double) {
    self.red = red
    self.green = green
    self.blue = blue
    self.alpha = alpha
  }

  /// The color of `0xRRGGBB`.
  public init(hex: UInt32, alpha: Double = 1) {
    self.init(
      red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255,
      alpha: alpha)
  }
}

/// One color per appearance: light, dark, and each with increased contrast.
public struct ColorPair: Equatable, Sendable {
  public var light: RGBA
  public var dark: RGBA
  public var lightContrast: RGBA
  public var darkContrast: RGBA

  /// A pair without values of its own for increased contrast keeps its light and dark ones there.
  public init(light: RGBA, dark: RGBA, lightContrast: RGBA? = nil, darkContrast: RGBA? = nil) {
    self.light = light
    self.dark = dark
    self.lightContrast = lightContrast ?? light
    self.darkContrast = darkContrast ?? dark
  }

  public func resolved(isDark: Bool, isIncreasedContrast: Bool) -> RGBA {
    switch (isDark, isIncreasedContrast) {
    case (false, false): light
    case (true, false): dark
    case (false, true): lightContrast
    case (true, true): darkContrast
    }
  }
}

/// The control points of a timing curve, as in CSS `cubic-bezier()`.
public struct CubicBezier: Equatable, Sendable {
  public var x1: Double
  public var y1: Double
  public var x2: Double
  public var y2: Double

  public init(x1: Double, y1: Double, x2: Double, y2: Double) {
    self.x1 = x1
    self.y1 = y1
    self.x2 = x2
    self.y2 = y2
  }
}
