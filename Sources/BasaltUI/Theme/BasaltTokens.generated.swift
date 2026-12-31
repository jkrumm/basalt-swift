// GENERATED FILE. DO NOT EDIT: `make tokens` writes it, `make check` fails when it is stale.
// Source: basalt-ui 3.88.0 — `basalt-ui tokens:css --format dtcg`
// swift-format-ignore-file

/// The basalt-ui tokens. One rem is 16 points; colors are sRGB in light, dark and both with increased contrast.
public enum BasaltTokens {
  public static let stagger: Double = 0.03
  public static let space: Double = 4

  public enum Surface {
    public static let canvas = ColorPair(light: RGBA(hex: 0xEFEFF3), dark: RGBA(hex: 0x27272A), lightContrast: RGBA(hex: 0xEFEFF3), darkContrast: RGBA(hex: 0x27272A))
    public static let inset = ColorPair(light: RGBA(hex: 0xECECF0), dark: RGBA(hex: 0x252528), lightContrast: RGBA(hex: 0xECECF0), darkContrast: RGBA(hex: 0x252528))
    public static let field = ColorPair(light: RGBA(hex: 0xFCFCFF), dark: RGBA(hex: 0x363639), lightContrast: RGBA(hex: 0xFCFCFF), darkContrast: RGBA(hex: 0x363639))
    public static let card = ColorPair(light: RGBA(hex: 0xF6F6FA), dark: RGBA(hex: 0x323235), lightContrast: RGBA(hex: 0xF6F6FA), darkContrast: RGBA(hex: 0x323235))
    public static let cardFace = ColorPair(light: RGBA(hex: 0xF3F3F7), dark: RGBA(hex: 0x2D2D30), lightContrast: RGBA(hex: 0xF3F3F7), darkContrast: RGBA(hex: 0x2D2D30))
    public static let raised = ColorPair(light: RGBA(hex: 0xF8F8FC), dark: RGBA(hex: 0x38383B), lightContrast: RGBA(hex: 0xF8F8FC), darkContrast: RGBA(hex: 0x38383B))
    public static let segment = ColorPair(light: RGBA(hex: 0xF8F8FC), dark: RGBA(hex: 0x454548), lightContrast: RGBA(hex: 0xF8F8FC), darkContrast: RGBA(hex: 0x454548))
  }

  public enum Ink {
    public static let ink = ColorPair(light: RGBA(hex: 0x262629), dark: RGBA(hex: 0xE5E5E9), lightContrast: RGBA(hex: 0x262629), darkContrast: RGBA(hex: 0xE5E5E9))
    public static let inkMuted = ColorPair(light: RGBA(hex: 0x525255), dark: RGBA(hex: 0xB6B6B9), lightContrast: RGBA(hex: 0x454548), darkContrast: RGBA(hex: 0xD8D8DC))
    public static let inkFaint = ColorPair(light: RGBA(hex: 0x656569), dark: RGBA(hex: 0xA1A1A5), lightContrast: RGBA(hex: 0x454548), darkContrast: RGBA(hex: 0xD8D8DC))
  }

  public enum Brand {
    public static let brand = ColorPair(light: RGBA(hex: 0x306495), dark: RGBA(hex: 0xA2C3F0), lightContrast: RGBA(hex: 0x004877), darkContrast: RGBA(hex: 0xBFDBFF))
    public static let brandFill = ColorPair(light: RGBA(hex: 0x4374A6), dark: RGBA(hex: 0x4374A6), lightContrast: RGBA(hex: 0x255C8D), darkContrast: RGBA(hex: 0x7BA9DE))
    public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x141C26))
  }

  public enum Status {
    public static let good = ColorPair(light: RGBA(hex: 0x246D42), dark: RGBA(hex: 0x65D38D), lightContrast: RGBA(hex: 0x004C24), darkContrast: RGBA(hex: 0x85F3AB))
    public static let warn = ColorPair(light: RGBA(hex: 0x875600), dark: RGBA(hex: 0xF3B148), lightContrast: RGBA(hex: 0x633700), darkContrast: RGBA(hex: 0xFFD7A1))
    public static let bad = ColorPair(light: RGBA(hex: 0xAA3636), dark: RGBA(hex: 0xFFA59C), lightContrast: RGBA(hex: 0x830C19), darkContrast: RGBA(hex: 0xFFD3CD))
    public static let info = ColorPair(light: RGBA(hex: 0x2C6192), dark: RGBA(hex: 0xA2C3F0), lightContrast: RGBA(hex: 0x004472), darkContrast: RGBA(hex: 0xC7DFFF))
    public static let goodTint = ColorPair(light: RGBA(hex: 0x246D42, alpha: 0.12), dark: RGBA(hex: 0x65D38D, alpha: 0.16), lightContrast: RGBA(hex: 0x004C24, alpha: 0.12), darkContrast: RGBA(hex: 0x85F3AB, alpha: 0.08))
    public static let warnTint = ColorPair(light: RGBA(hex: 0x875600, alpha: 0.12), dark: RGBA(hex: 0xF3B148, alpha: 0.16), lightContrast: RGBA(hex: 0x633700, alpha: 0.12), darkContrast: RGBA(hex: 0xFFD7A1, alpha: 0.08))
    public static let badTint = ColorPair(light: RGBA(hex: 0xAA3636, alpha: 0.12), dark: RGBA(hex: 0xFFA59C, alpha: 0.16), lightContrast: RGBA(hex: 0x830C19, alpha: 0.12), darkContrast: RGBA(hex: 0xFFD3CD, alpha: 0.08))
    public static let infoTint = ColorPair(light: RGBA(hex: 0x2C6192, alpha: 0.12), dark: RGBA(hex: 0xA2C3F0, alpha: 0.16), lightContrast: RGBA(hex: 0x004472, alpha: 0.12), darkContrast: RGBA(hex: 0xC7DFFF, alpha: 0.08))
    public static let neutralTint = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.075), dark: RGBA(hex: 0xE5E5E9, alpha: 0.09), lightContrast: RGBA(hex: 0x262629, alpha: 0.075), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.09))
  }

  public enum Viz {
    public static let line = ColorPair(light: RGBA(hex: 0x77777A), dark: RGBA(hex: 0x969699), lightContrast: RGBA(hex: 0x6A6A6E), darkContrast: RGBA(hex: 0x969699))
    public static let dimBar = ColorPair(light: RGBA(hex: 0xA5A5A9), dark: RGBA(hex: 0x59595C), lightContrast: RGBA(hex: 0xA5A5A9), darkContrast: RGBA(hex: 0x59595C))
    public static let chart1 = ColorPair(light: RGBA(hex: 0x4374A6), dark: RGBA(hex: 0x4374A6), lightContrast: RGBA(hex: 0x255C8D), darkContrast: RGBA(hex: 0x7BA9DE))
    public static let chart2 = ColorPair(light: RGBA(hex: 0xCA6E00), dark: RGBA(hex: 0xCA864D), lightContrast: RGBA(hex: 0x8F5C29), darkContrast: RGBA(hex: 0xBC844F))
    public static let chart3 = ColorPair(light: RGBA(hex: 0xE15759), dark: RGBA(hex: 0xCB6C69), lightContrast: RGBA(hex: 0x88282A), darkContrast: RGBA(hex: 0xF98B84))
    public static let chart4 = ColorPair(light: RGBA(hex: 0x50918C), dark: RGBA(hex: 0x76B7B2), lightContrast: RGBA(hex: 0x2F726A), darkContrast: RGBA(hex: 0x7ABBB3))
    public static let chart5 = ColorPair(light: RGBA(hex: 0x509846), dark: RGBA(hex: 0x6B9C64), lightContrast: RGBA(hex: 0x433486), darkContrast: RGBA(hex: 0x9981DE))
    public static let seq1 = ColorPair(light: RGBA(hex: 0xD8E3F4), dark: RGBA(hex: 0x394351), lightContrast: RGBA(hex: 0xD8E3F4), darkContrast: RGBA(hex: 0x394351))
    public static let seq2 = ColorPair(light: RGBA(hex: 0xB0C2DE), dark: RGBA(hex: 0x485B73), lightContrast: RGBA(hex: 0xB0C2DE), darkContrast: RGBA(hex: 0x485B73))
    public static let seq3 = ColorPair(light: RGBA(hex: 0x87A3C8), dark: RGBA(hex: 0x5D799D), lightContrast: RGBA(hex: 0x87A3C8), darkContrast: RGBA(hex: 0x5D799D))
    public static let seq4 = ColorPair(light: RGBA(hex: 0x5F84B0), dark: RGBA(hex: 0x7A9ECB), lightContrast: RGBA(hex: 0x5F84B0), darkContrast: RGBA(hex: 0x7A9ECB))
    public static let seq5 = ColorPair(light: RGBA(hex: 0x326697), dark: RGBA(hex: 0x98C4FC), lightContrast: RGBA(hex: 0x326697), darkContrast: RGBA(hex: 0x98C4FC))
    public static let grid = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.1), dark: RGBA(hex: 0xE5E5E9, alpha: 0.1), lightContrast: RGBA(hex: 0x262629, alpha: 0.1), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.1))
    public static let crosshair = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.4), dark: RGBA(hex: 0xE5E5E9, alpha: 0.4), lightContrast: RGBA(hex: 0x262629, alpha: 0.4), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.4))
  }

  public enum Interaction {
    public static let hover = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.05), dark: RGBA(hex: 0xE5E5E9, alpha: 0.07), lightContrast: RGBA(hex: 0x262629, alpha: 0.05), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.07))
    public static let selected = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.075), dark: RGBA(hex: 0xE5E5E9, alpha: 0.09), lightContrast: RGBA(hex: 0x262629, alpha: 0.075), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.09))
    public static let scrim = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.45), dark: RGBA(hex: 0x000000, alpha: 0.6), lightContrast: RGBA(hex: 0x262629, alpha: 0.45), darkContrast: RGBA(hex: 0x000000, alpha: 0.6))
    public static let scrimWash = ColorPair(light: RGBA(hex: 0xEFEFF3, alpha: 0.5), dark: RGBA(hex: 0x27272A, alpha: 0.5), lightContrast: RGBA(hex: 0xEFEFF3, alpha: 0.5), darkContrast: RGBA(hex: 0x27272A, alpha: 0.5))
  }

  public enum Line {
    public static let hairline = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.09), dark: RGBA(hex: 0xE5E5E9, alpha: 0.09), lightContrast: RGBA(hex: 0x262629, alpha: 0.35), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.25))
    public static let input = ColorPair(light: RGBA(hex: 0x262629, alpha: 0.2), dark: RGBA(hex: 0xE5E5E9, alpha: 0.2), lightContrast: RGBA(hex: 0x262629, alpha: 0.51), darkContrast: RGBA(hex: 0xE5E5E9, alpha: 0.42))
  }

  /// The accents besides the default blue: each holds every role an accent may change.
  public enum Accent {
    public enum Violet {
      public static let brand = ColorPair(light: RGBA(hex: 0x7646C0), dark: RGBA(hex: 0xCEB8E6), lightContrast: RGBA(hex: 0x5528A0), darkContrast: RGBA(hex: 0xE6D0FF))
      public static let brandFill = ColorPair(light: RGBA(hex: 0x8856D2), dark: RGBA(hex: 0x8856D2), lightContrast: RGBA(hex: 0x6C3DB6), darkContrast: RGBA(hex: 0xC08FFF))
      public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x1E1A24))
      public static let info = ColorPair(light: RGBA(hex: 0x7343BD), dark: RGBA(hex: 0xCEB8E6), lightContrast: RGBA(hex: 0x50249B), darkContrast: RGBA(hex: 0xEAD4FF))
      public static let infoTint = ColorPair(light: RGBA(hex: 0x7343BD, alpha: 0.12), dark: RGBA(hex: 0xCEB8E6, alpha: 0.16), lightContrast: RGBA(hex: 0x50249B, alpha: 0.12), darkContrast: RGBA(hex: 0xEAD4FF, alpha: 0.08))
      public static let chart1 = ColorPair(light: RGBA(hex: 0x8856D2), dark: RGBA(hex: 0x8856D2), lightContrast: RGBA(hex: 0x6C3DB6), darkContrast: RGBA(hex: 0xC08FFF))
      public static let chart2 = ColorPair(light: RGBA(hex: 0xCA6E00), dark: RGBA(hex: 0xCA864D), lightContrast: RGBA(hex: 0x8F5C29), darkContrast: RGBA(hex: 0xBC844F))
      public static let chart3 = ColorPair(light: RGBA(hex: 0xE15759), dark: RGBA(hex: 0xCB6C69), lightContrast: RGBA(hex: 0x88282A), darkContrast: RGBA(hex: 0xF98B84))
      public static let chart4 = ColorPair(light: RGBA(hex: 0x50918C), dark: RGBA(hex: 0x76B7B2), lightContrast: RGBA(hex: 0x2F726A), darkContrast: RGBA(hex: 0x7ABBB3))
      public static let chart5 = ColorPair(light: RGBA(hex: 0x509846), dark: RGBA(hex: 0x6B9C64), lightContrast: RGBA(hex: 0x275D80), darkContrast: RGBA(hex: 0x6495BA))
      public static let seq1 = ColorPair(light: RGBA(hex: 0xEEDBFF), dark: RGBA(hex: 0x4B3C5C), lightContrast: RGBA(hex: 0xEEDBFF), darkContrast: RGBA(hex: 0x4B3C5C))
      public static let seq2 = ColorPair(light: RGBA(hex: 0xD3B4F6), dark: RGBA(hex: 0x674E88), lightContrast: RGBA(hex: 0xD3B4F6), darkContrast: RGBA(hex: 0x674E88))
      public static let seq3 = ColorPair(light: RGBA(hex: 0xB78EE8), dark: RGBA(hex: 0x8B65BB), lightContrast: RGBA(hex: 0xB78EE8), darkContrast: RGBA(hex: 0x8B65BB))
      public static let seq4 = ColorPair(light: RGBA(hex: 0x986BD5), dark: RGBA(hex: 0xB485F2), lightContrast: RGBA(hex: 0x986BD5), darkContrast: RGBA(hex: 0xB485F2))
      public static let seq5 = ColorPair(light: RGBA(hex: 0x7848C2), dark: RGBA(hex: 0xD6B1FF), lightContrast: RGBA(hex: 0x7848C2), darkContrast: RGBA(hex: 0xD6B1FF))
    }

    public enum Rose {
      public static let brand = ColorPair(light: RGBA(hex: 0xB03343), dark: RGBA(hex: 0xF2B0B0), lightContrast: RGBA(hex: 0x8D0828), darkContrast: RGBA(hex: 0xFFCDCC))
      public static let brandFill = ColorPair(light: RGBA(hex: 0xC34551), dark: RGBA(hex: 0xC34551), lightContrast: RGBA(hex: 0xA6283B), darkContrast: RGBA(hex: 0xFF7F85))
      public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x261818))
      public static let info = ColorPair(light: RGBA(hex: 0xAD2F40), dark: RGBA(hex: 0xF2B0B0), lightContrast: RGBA(hex: 0x850023), darkContrast: RGBA(hex: 0xFFD2D2))
      public static let infoTint = ColorPair(light: RGBA(hex: 0xAD2F40, alpha: 0.12), dark: RGBA(hex: 0xF2B0B0, alpha: 0.16), lightContrast: RGBA(hex: 0x850023, alpha: 0.12), darkContrast: RGBA(hex: 0xFFD2D2, alpha: 0.08))
      public static let chart1 = ColorPair(light: RGBA(hex: 0xC34551), dark: RGBA(hex: 0xC34551), lightContrast: RGBA(hex: 0xA6283B), darkContrast: RGBA(hex: 0xFF7F85))
      public static let chart2 = ColorPair(light: RGBA(hex: 0xCA6E00), dark: RGBA(hex: 0xCA864D), lightContrast: RGBA(hex: 0x934D92), darkContrast: RGBA(hex: 0xBF76BD))
      public static let chart3 = ColorPair(light: RGBA(hex: 0x50918C), dark: RGBA(hex: 0x76B7B2), lightContrast: RGBA(hex: 0x074A6C), darkContrast: RGBA(hex: 0x85B5DC))
      public static let chart4 = ColorPair(light: RGBA(hex: 0x509846), dark: RGBA(hex: 0x6B9C64), lightContrast: RGBA(hex: 0x4D3400), darkContrast: RGBA(hex: 0xAE8A4B))
      public static let chart5 = ColorPair(light: RGBA(hex: 0x934D92), dark: RGBA(hex: 0x9E579C), lightContrast: RGBA(hex: 0x1E635B), darkContrast: RGBA(hex: 0x84C7BE))
      public static let seq1 = ColorPair(light: RGBA(hex: 0xFFD9D8), dark: RGBA(hex: 0x5B3939), lightContrast: RGBA(hex: 0xFFD9D8), darkContrast: RGBA(hex: 0x5B3939))
      public static let seq2 = ColorPair(light: RGBA(hex: 0xF5AFAF), dark: RGBA(hex: 0x84484A), lightContrast: RGBA(hex: 0xF5AFAF), darkContrast: RGBA(hex: 0x84484A))
      public static let seq3 = ColorPair(light: RGBA(hex: 0xE48688), dark: RGBA(hex: 0xB55D60), lightContrast: RGBA(hex: 0xE48688), darkContrast: RGBA(hex: 0xB55D60))
      public static let seq4 = ColorPair(light: RGBA(hex: 0xCC5F65), dark: RGBA(hex: 0xEA7A7E), lightContrast: RGBA(hex: 0xCC5F65), darkContrast: RGBA(hex: 0xEA7A7E))
      public static let seq5 = ColorPair(light: RGBA(hex: 0xB33544), dark: RGBA(hex: 0xFFAAAA), lightContrast: RGBA(hex: 0xB33544), darkContrast: RGBA(hex: 0xFFAAAA))
    }

    public enum Orange {
      public static let brand = ColorPair(light: RGBA(hex: 0xA54212), dark: RGBA(hex: 0xECB59D), lightContrast: RGBA(hex: 0x812300), darkContrast: RGBA(hex: 0xFFCFB9))
      public static let brandFill = ColorPair(light: RGBA(hex: 0xB95222), dark: RGBA(hex: 0xB95222), lightContrast: RGBA(hex: 0x9B3908), darkContrast: RGBA(hex: 0xF88854))
      public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x251913))
      public static let info = ColorPair(light: RGBA(hex: 0xA23F0F), dark: RGBA(hex: 0xECB59D), lightContrast: RGBA(hex: 0x7C1E00), darkContrast: RGBA(hex: 0xFFD4C1))
      public static let infoTint = ColorPair(light: RGBA(hex: 0xA23F0F, alpha: 0.12), dark: RGBA(hex: 0xECB59D, alpha: 0.16), lightContrast: RGBA(hex: 0x7C1E00, alpha: 0.12), darkContrast: RGBA(hex: 0xFFD4C1, alpha: 0.08))
      public static let chart1 = ColorPair(light: RGBA(hex: 0xB95222), dark: RGBA(hex: 0xB95222), lightContrast: RGBA(hex: 0x9B3908), darkContrast: RGBA(hex: 0xF88854))
      public static let chart2 = ColorPair(light: RGBA(hex: 0x50918C), dark: RGBA(hex: 0x76B7B2), lightContrast: RGBA(hex: 0x2F726A), darkContrast: RGBA(hex: 0x5A9B93))
      public static let chart3 = ColorPair(light: RGBA(hex: 0x509846), dark: RGBA(hex: 0x6B9C64), lightContrast: RGBA(hex: 0x783478), darkContrast: RGBA(hex: 0xD086CD))
      public static let chart4 = ColorPair(light: RGBA(hex: 0x934D92), dark: RGBA(hex: 0x9E579C), lightContrast: RGBA(hex: 0x861741), darkContrast: RGBA(hex: 0xFF9DB5))
      public static let chart5 = ColorPair(light: RGBA(hex: 0x674A0C), dark: RGBA(hex: 0xD6AF6E), lightContrast: RGBA(hex: 0x386C8F), darkContrast: RGBA(hex: 0x90C0E7))
      public static let seq1 = ColorPair(light: RGBA(hex: 0xFFDACA), dark: RGBA(hex: 0x593B2D), lightContrast: RGBA(hex: 0xFFDACA), darkContrast: RGBA(hex: 0x593B2D))
      public static let seq2 = ColorPair(light: RGBA(hex: 0xF2B397), dark: RGBA(hex: 0x804C35), lightContrast: RGBA(hex: 0xF2B397), darkContrast: RGBA(hex: 0x804C35))
      public static let seq3 = ColorPair(light: RGBA(hex: 0xDE8C68), dark: RGBA(hex: 0xAE6341), lightContrast: RGBA(hex: 0xDE8C68), darkContrast: RGBA(hex: 0xAE6341))
      public static let seq4 = ColorPair(light: RGBA(hex: 0xC4683E), dark: RGBA(hex: 0xE28257), lightContrast: RGBA(hex: 0xC4683E), darkContrast: RGBA(hex: 0xE28257))
      public static let seq5 = ColorPair(light: RGBA(hex: 0xA84414), dark: RGBA(hex: 0xFFAD87), lightContrast: RGBA(hex: 0xA84414), darkContrast: RGBA(hex: 0xFFAD87))
    }

    public enum Green {
      public static let brand = ColorPair(light: RGBA(hex: 0x187034), dark: RGBA(hex: 0xA1CBA6), lightContrast: RGBA(hex: 0x005118), darkContrast: RGBA(hex: 0xB8E4BD))
      public static let brandFill = ColorPair(light: RGBA(hex: 0x2D8043), dark: RGBA(hex: 0x2D8043), lightContrast: RGBA(hex: 0x0A672C), darkContrast: RGBA(hex: 0x66B775))
      public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x141E15))
      public static let info = ColorPair(light: RGBA(hex: 0x146D31), dark: RGBA(hex: 0xA1CBA6), lightContrast: RGBA(hex: 0x004D14), darkContrast: RGBA(hex: 0xBCE8C1))
      public static let infoTint = ColorPair(light: RGBA(hex: 0x146D31, alpha: 0.12), dark: RGBA(hex: 0xA1CBA6, alpha: 0.16), lightContrast: RGBA(hex: 0x004D14, alpha: 0.12), darkContrast: RGBA(hex: 0xBCE8C1, alpha: 0.08))
      public static let chart1 = ColorPair(light: RGBA(hex: 0x2D8043), dark: RGBA(hex: 0x2D8043), lightContrast: RGBA(hex: 0x0A672C), darkContrast: RGBA(hex: 0x66B775))
      public static let chart2 = ColorPair(light: RGBA(hex: 0x784916), dark: RGBA(hex: 0xC28954), lightContrast: RGBA(hex: 0x2F726A), darkContrast: RGBA(hex: 0x5A9B93))
      public static let chart3 = ColorPair(light: RGBA(hex: 0x71111A), dark: RGBA(hex: 0xFF908A), lightContrast: RGBA(hex: 0x783478), darkContrast: RGBA(hex: 0xD086CD))
      public static let chart4 = ColorPair(light: RGBA(hex: 0x50918C), dark: RGBA(hex: 0x76B7B2), lightContrast: RGBA(hex: 0x750034), darkContrast: RGBA(hex: 0xFF9DB5))
      public static let chart5 = ColorPair(light: RGBA(hex: 0x934D92), dark: RGBA(hex: 0x9E579C), lightContrast: RGBA(hex: 0x003858), darkContrast: RGBA(hex: 0x90C0E7))
      public static let seq1 = ColorPair(light: RGBA(hex: 0xD1E9D3), dark: RGBA(hex: 0x334736), lightContrast: RGBA(hex: 0xD1E9D3), darkContrast: RGBA(hex: 0x334736))
      public static let seq2 = ColorPair(light: RGBA(hex: 0xA4CBA8), dark: RGBA(hex: 0x3E6144), lightContrast: RGBA(hex: 0xA4CBA8), darkContrast: RGBA(hex: 0x3E6144))
      public static let seq3 = ColorPair(light: RGBA(hex: 0x77AD7F), dark: RGBA(hex: 0x4E8357), lightContrast: RGBA(hex: 0x77AD7F), darkContrast: RGBA(hex: 0x4E8357))
      public static let seq4 = ColorPair(light: RGBA(hex: 0x4D8F59), dark: RGBA(hex: 0x67AA72), lightContrast: RGBA(hex: 0x4D8F59), darkContrast: RGBA(hex: 0x67AA72))
      public static let seq5 = ColorPair(light: RGBA(hex: 0x1B7236), dark: RGBA(hex: 0x81D38F), lightContrast: RGBA(hex: 0x1B7236), darkContrast: RGBA(hex: 0x81D38F))
    }

    public enum Teal {
      public static let brand = ColorPair(light: RGBA(hex: 0x016D64), dark: RGBA(hex: 0x83CFC4), lightContrast: RGBA(hex: 0x004E46), darkContrast: RGBA(hex: 0x9AE7DC))
      public static let brandFill = ColorPair(light: RGBA(hex: 0x217E74), dark: RGBA(hex: 0x217E74), lightContrast: RGBA(hex: 0x00645B), darkContrast: RGBA(hex: 0x5FB5A9))
      public static let onBrand = ColorPair(light: RGBA(hex: 0xFFFFFF), dark: RGBA(hex: 0xFFFFFF), lightContrast: RGBA(hex: 0xFFFFFF), darkContrast: RGBA(hex: 0x0D1F1C))
      public static let info = ColorPair(light: RGBA(hex: 0x006B61), dark: RGBA(hex: 0x83CFC4), lightContrast: RGBA(hex: 0x004B43), darkContrast: RGBA(hex: 0x9FEBE0))
      public static let infoTint = ColorPair(light: RGBA(hex: 0x006B61, alpha: 0.12), dark: RGBA(hex: 0x83CFC4, alpha: 0.16), lightContrast: RGBA(hex: 0x004B43, alpha: 0.12), darkContrast: RGBA(hex: 0x9FEBE0, alpha: 0.08))
      public static let chart1 = ColorPair(light: RGBA(hex: 0x217E74), dark: RGBA(hex: 0x217E74), lightContrast: RGBA(hex: 0x00645B), darkContrast: RGBA(hex: 0x5FB5A9))
      public static let chart2 = ColorPair(light: RGBA(hex: 0xCA6E00), dark: RGBA(hex: 0xCA864D), lightContrast: RGBA(hex: 0x835220), darkContrast: RGBA(hex: 0xBC844F))
      public static let chart3 = ColorPair(light: RGBA(hex: 0xE15759), dark: RGBA(hex: 0xCB6C69), lightContrast: RGBA(hex: 0x00480C), darkContrast: RGBA(hex: 0x86C47F))
      public static let chart4 = ColorPair(light: RGBA(hex: 0x276528), dark: RGBA(hex: 0x86C47F), lightContrast: RGBA(hex: 0x934D92), darkContrast: RGBA(hex: 0xE79BE4))
      public static let chart5 = ColorPair(light: RGBA(hex: 0xAE66AC), dark: RGBA(hex: 0xAE66AC), lightContrast: RGBA(hex: 0x074A6C), darkContrast: RGBA(hex: 0x6495BA))
      public static let seq1 = ColorPair(light: RGBA(hex: 0xD0E7E3), dark: RGBA(hex: 0x324643), lightContrast: RGBA(hex: 0xD0E7E3), darkContrast: RGBA(hex: 0x324643))
      public static let seq2 = ColorPair(light: RGBA(hex: 0xA1C9C3), dark: RGBA(hex: 0x3C605B), lightContrast: RGBA(hex: 0xA1C9C3), darkContrast: RGBA(hex: 0x3C605B))
      public static let seq3 = ColorPair(light: RGBA(hex: 0x73ABA3), dark: RGBA(hex: 0x4A8179), lightContrast: RGBA(hex: 0x73ABA3), darkContrast: RGBA(hex: 0x4A8179))
      public static let seq4 = ColorPair(light: RGBA(hex: 0x478D84), dark: RGBA(hex: 0x61A79E), lightContrast: RGBA(hex: 0x478D84), darkContrast: RGBA(hex: 0x61A79E))
      public static let seq5 = ColorPair(light: RGBA(hex: 0x077066), dark: RGBA(hex: 0x7AD0C4), lightContrast: RGBA(hex: 0x077066), darkContrast: RGBA(hex: 0x7AD0C4))
    }
  }

  /// Corner radii in points.
  public enum Radius {
    public static let card: Double = 14
    public static let inset: Double = 10
    public static let ctrl: Double = 8
    public static let chip: Double = 5
  }

  /// Control sizes in points.
  public enum Size {
    public static let ctlH: Double = 28
    public static let rowH: Double = 32
    public static let icon: Double = 16
    public static let hit: Double = 24
  }

  /// Font weights on the CSS scale (400 is regular).
  public enum Weight {
    public static let body: Int = 400
    public static let medium: Int = 500
    public static let strong: Int = 600
  }

  /// Letter spacing in em: multiply by the font size.
  public enum Tracking {
    public static let head: Double = -0.01
    public static let label: Double = 0.06
  }

  /// Type sizes in points.
  public enum TextSize {
    public static let micro: Double = 11
    public static let xs: Double = 12
    public static let sm: Double = 13
    public static let md: Double = 15
    public static let base: Double = 16
    public static let lg: Double = 18
    public static let answer: Double = 24
    public static let stat: Double = 20
    public static let display: Double = 30
  }

  /// Line heights in points.
  public enum LineHeight {
    public static let micro: Double = 16
    public static let xs: Double = 16
    public static let sm: Double = 20
    public static let md: Double = 20
    public static let base: Double = 24
    public static let lg: Double = 24
    public static let answer: Double = 32
    public static let stat: Double = 24
    public static let display: Double = 30
  }

  /// Durations in seconds.
  public enum Duration {
    public static let fast: Double = 0.15
    public static let base: Double = 0.25
    public static let slow: Double = 0.4
  }

  public enum Easing {
    public static let standard: CubicBezier = CubicBezier(x1: 0.4, y1: 0, x2: 0.2, y2: 1)
    public static let enter: CubicBezier = CubicBezier(x1: 0, y1: 0, x2: 0.2, y2: 1)
    public static let exit: CubicBezier = CubicBezier(x1: 0.4, y1: 0, x2: 1, y2: 1)
    public static let linear: CubicBezier = CubicBezier(x1: 0, y1: 0, x2: 1, y2: 1)
  }

  /// Vertical rhythm in points.
  public enum Rhythm {
    public static let step1: Double = 12
    public static let step2: Double = 20
    public static let step3: Double = 32
  }
}
