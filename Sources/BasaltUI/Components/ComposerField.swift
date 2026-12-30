import SwiftUI

/// The text of a composer: no frame, no counter, it fills the space it is given and scrolls past that. Focused on appear.
public struct ComposerField: View {
  @Binding private var text: String
  @FocusState private var isFocused: Bool
  @Environment(\.basaltDensity) private var density
  private let placeholder: String

  // UIKit insets an editor's text from the top, AppKit does not.
  #if os(iOS)
    private static let editorTopInset = Theme.Spacing.sm
  #else
    private static let editorTopInset: CGFloat = 0
  #endif

  public init(text: Binding<String>, placeholder: String) {
    _text = text
    self.placeholder = placeholder
  }

  public var body: some View {
    TextEditor(text: $text)
      .focused($isFocused)
      .scrollContentBackground(.hidden)
      .densityFont(touch: .body, desktop: .body)
      .foregroundStyle(Theme.Ink.primary)
      .frame(minHeight: density.pick(touch: Theme.Spacing.tapTarget, desktop: Theme.Spacing.controlHeight))
      .overlay(alignment: .topLeading) {
        if text.isEmpty {
          Text(verbatim: placeholder)
            .densityFont(touch: .body, desktop: .body)
            .foregroundStyle(Theme.Ink.faint)
            // Where the editor puts its first character, which is the platform's doing and not the density's.
            .padding(.top, Self.editorTopInset)
            .padding(.leading, Theme.Spacing.editorInset)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
      }
      .accessibilityLabel(Text(verbatim: placeholder))
      .accessibilityIdentifier("composer.field")
      .task { isFocused = true }
  }
}
