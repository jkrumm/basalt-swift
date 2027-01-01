import BasaltUI
import SwiftUI

struct Fixture: View {
  let isOn: Bool

  var body: some View {
    Color.clear
      .basaltAnimation(Theme.Motion.selection, value: isOn)
      .task { withBasaltAnimation(Theme.Motion.selection) {} }
  }
}
