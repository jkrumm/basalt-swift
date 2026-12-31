import SwiftUI

struct Fixture: View {
  let isOn: Bool

  var body: some View {
    Color.clear.animation(.default, value: isOn)
  }
}
