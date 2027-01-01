import BasaltApp
import BasaltUI
import SwiftUI

public struct SettingsView: View {
  private let loginItem: any LoginItem

  /// Tests and pictures pass `InMemoryLoginItem()`, which registers nothing.
  public init(loginItem: any LoginItem = SMAppServiceLoginItem()) {
    self.loginItem = loginItem
  }

  public var body: some View {
    Form {
      LoginItemRow(loginItem)
    }
    .formStyle(.grouped)
    .frame(width: 420)
    .fixedSize(horizontal: false, vertical: true)
  }
}
