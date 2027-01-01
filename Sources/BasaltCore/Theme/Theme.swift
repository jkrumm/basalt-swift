import SwiftUI

/// The basalt tokens by what they are for. Colors follow the appearance they are drawn in.
public enum Theme {
  public enum Surface {
    public static let background = Color(BasaltTokens.Surface.canvas)
    public static let panel = Color(BasaltTokens.Surface.card)
    public static let elevated = Color(BasaltTokens.Surface.raised)
    public static let subtle = Color(BasaltTokens.Surface.inset)
    /// The ring around a surface: ink at a low alpha, so it reads on every surface. The same line as ``hairline``.
    public static let border = Color(BasaltTokens.Line.hairline)
    public static let hairline = Color(BasaltTokens.Line.hairline)
  }

  public enum Ink {
    public static let primary = Color(BasaltTokens.Ink.ink)
    public static let secondary = Color(BasaltTokens.Ink.inkMuted)
    public static let muted = Color(BasaltTokens.Ink.inkMuted)
    public static let faint = Color(BasaltTokens.Ink.inkFaint)
  }

  public enum Accent {
    /// Accent for text, icons and focus rings.
    public static let tint = Color(BasaltTokens.Brand.brand)
    /// Accent for filled controls; pair with ``onFill``.
    public static let fill = Color(BasaltTokens.Brand.brandFill)
    public static let onFill = Color(BasaltTokens.Brand.onBrand)
  }

  public enum Status {
    public static let excellent = Color(BasaltTokens.Status.good)
    public static let good = Color(BasaltTokens.Status.good)
    public static let warn = Color(BasaltTokens.Status.warn)
    public static let bad = Color(BasaltTokens.Status.bad)
    public static let neutral = Color(BasaltTokens.Ink.inkMuted)

    /// The fills behind a status: a low alpha of the same colour, under ``Ink/primary`` text.
    public static let goodTint = Color(BasaltTokens.Status.goodTint)
    public static let warnTint = Color(BasaltTokens.Status.warnTint)
    public static let badTint = Color(BasaltTokens.Status.badTint)
    public static let neutralTint = Color(BasaltTokens.Status.neutralTint)
  }

  public static let divider = Color(BasaltTokens.Line.hairline)

  public enum Radius {
    public static let card = CGFloat(BasaltTokens.Radius.card)
    public static let control = CGFloat(BasaltTokens.Radius.ctrl)
    public static let tight = CGFloat(BasaltTokens.Radius.chip)
    public static let fine = CGFloat(BasaltTokens.Radius.chip)
    public static let floating = CGFloat(BasaltTokens.Radius.inset)
  }
}
