import SwiftUI

/// What a status says, which picks its symbol and colour.
public enum StatusKind: CaseIterable, Sendable {
  case bad, warn, good, neutral

  var symbol: String {
    switch self {
    case .bad: "xmark.octagon.fill"
    case .warn: "exclamationmark.triangle.fill"
    case .good: "checkmark.circle.fill"
    case .neutral: "info.circle"
    }
  }

  var color: Color {
    switch self {
    case .bad: Theme.Status.bad
    case .warn: Theme.Status.warn
    case .good: Theme.Status.good
    case .neutral: Theme.Status.neutral
    }
  }

  /// Only a problem colours its words too.
  var textColor: Color {
    switch self {
    case .bad, .warn: color
    case .good, .neutral: Theme.Ink.primary
    }
  }

  var tint: Color {
    switch self {
    case .bad: Theme.Status.badTint
    case .warn: Theme.Status.warnTint
    case .good: Theme.Status.goodTint
    case .neutral: Color.primary.opacity(0.06)
    }
  }

  /// What VoiceOver reads for a status: the symbol's meaning in words, then the text.
  func spoken(_ text: String) -> String {
    let word: String? =
      switch self {
      case .bad: String(localized: "Error", bundle: #bundle, comment: "Read before the text of a failed status")
      case .warn: String(localized: "Warning", bundle: #bundle, comment: "Read before the text of a warning")
      case .good: String(localized: "OK", bundle: #bundle, comment: "Read before the text of a good status")
      case .neutral: nil
      }
    return word.map { "\($0), \(text)" } ?? text
  }
}

/// A status: a symbol and a text that wraps and can be selected. An empty text draws nothing.
public struct StatusLabel: View {
  private let kind: StatusKind
  private let text: String
  @Environment(\.basaltDensity) private var density

  public init(_ kind: StatusKind, _ text: String) {
    self.kind = kind
    self.text = text
  }

  public var body: some View {
    if !text.isEmpty {
      HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.snug) {
        Image(systemName: kind.symbol).foregroundStyle(kind.color)
        Text(text)
          .foregroundStyle(kind.textColor)
          .fixedSize(horizontal: false, vertical: true)
          .textSelection(.enabled)
      }
      .font(.system(density.textStyle))
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(Text(kind.spoken(text)))
    }
  }
}
