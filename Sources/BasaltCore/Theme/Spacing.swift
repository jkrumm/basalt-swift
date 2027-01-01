import CoreGraphics

extension Theme {
  /// The one spacing scale, in points. A view takes a step or a role from here and never carries a literal; a role names
  /// where a step is used, so a value changes in one place. Written by hand: the basalt-ui export has no such steps.
  public enum Spacing {
    // MARK: Steps
    public static let hair: CGFloat = 2
    public static let tick: CGFloat = 3
    public static let xs: CGFloat = 4
    public static let snug: CGFloat = 6
    public static let sm: CGFloat = 8
    public static let cozy: CGFloat = 10
    public static let md: CGFloat = 12
    public static let inset: CGFloat = 14
    public static let lg: CGFloat = 16
    public static let gutter: CGFloat = 20
    public static let xl: CGFloat = 24
  }
}

// MARK: Roles

extension Theme.Spacing {
  /// Leading and trailing margin of a screen's content: title, section labels, rows, chip rows.
  public static let screenMargin = gutter
  /// Gap above a section label, and below it before the first row.
  public static let sectionTop = inset
  public static let sectionBottom = snug

  /// A list row: vertical padding, gap between its columns, gap between its lines.
  public static let rowVertical = md
  public static let rowColumnGap = md
  public static let rowLineGap = tick
  /// The vertical padding of a row whose two tight lines stay under 64 pt at the default text size.
  public static let rowVerticalCompact = cozy

  /// Chips: gap between them in a row, padding inside one, and the two heights.
  public static let chipGap = snug
  public static let chipInsetHorizontal = md
  public static let chipHeight: CGFloat = 30
  public static let chipHeightLarge: CGFloat = 36

  /// A bottom sheet's side and bottom inset.
  public static let sheetInset: CGFloat = 18

  /// The smallest area a control answers taps in (Apple's 44 pt); a smaller visual is padded to it with a content shape.
  public static let tapTarget: CGFloat = 44
  /// The same for a pointer: the Mac's 24 pt.
  public static let pointerTarget: CGFloat = 24

  /// Floating bars (search, tab dock, record): side inset and gap between neighbours.
  public static let barInset = inset
  public static let barGap = cozy
  /// A floating bar's height and the diameter of its round buttons.
  public static let barControlSize = tapTarget
  /// The drawn height of a record capsule, inside a ``tapTarget`` hit area.
  public static let recordButtonHeight: CGFloat = 36

  /// The lowest a notice strip is, the height of a desktop control.
  public static let noticeHeight: CGFloat = 28

  /// Control heights on a desktop; touch takes the chip heights and ``tapTarget``.
  public static let controlHeightSmall: CGFloat = 22
  public static let controlHeight: CGFloat = 28
  public static let controlHeightLarge: CGFloat = 32

  /// Where a text editor puts its first character from its leading edge.
  public static let editorInset: CGFloat = 5

  /// Padding inside a card.
  public static let cardInsetHorizontal = inset
  public static let cardInsetVertical = md
}

/// Chat bubbles: the user's on the right, the answer on the left.
extension Theme.Spacing {
  /// Padding inside a bubble: tight, so a thread shows more of the conversation per screen.
  public static let bubbleInsetHorizontal = md
  public static let bubbleInsetVertical = sm
  /// Bubble content to the footer's hairline, and the hairline to the footer.
  public static let bubbleFooterGap = snug
  /// Between two turns of a conversation: the sides and the two surfaces tell the speakers apart, not the gap.
  public static let turnGap = sm
  /// The corner radius, and the small one at the corner that points at the speaker.
  public static let bubbleRadius: CGFloat = 18
  public static let bubbleTailRadius = xs
  /// The widest a bubble grows, as a fraction of the row.
  public static let bubbleUserWidthFraction: CGFloat = 0.9
  public static let bubbleAssistantWidthFraction: CGFloat = 0.95
  /// Bubble to the time caption under it, and the caption's inset from the bubble's edge.
  public static let bubbleCaptionGap = hair
  public static let bubbleCaptionInset = snug
}
