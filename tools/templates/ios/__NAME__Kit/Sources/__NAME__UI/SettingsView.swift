import BasaltUI
import SwiftUI
import UIKit

public struct SettingsView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL

  public init() {}

  public var body: some View {
    NavigationStack {
      Form {
        Section {
          LabeledContent("Version", value: version)
          Button("Open iPhone Settings") {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
          }
        }
        .listRowBackground(Theme.Surface.panel)
        // __IF_GALLERY__
        Section {
          NavigationLink("Gallery") { GalleryView() }
        }
        .listRowBackground(Theme.Surface.panel)
        // __END__
      }
      .scrollContentBackground(.hidden)
      .background(Theme.Surface.background)
      .navigationTitle("Settings")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
      }
    }
  }

  private var version: String {
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
  }
}
