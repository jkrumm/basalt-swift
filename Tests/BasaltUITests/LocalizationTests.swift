import Foundation
import Testing

/// Reads the catalog itself: a command-line build may copy it without compiling it, so a lookup would prove nothing there.
struct LocalizationTests {
  private struct Catalog: Decodable {
    struct Entry: Decodable {
      struct Localization: Decodable {
        struct Unit: Decodable { let state: String }
        let stringUnit: Unit
      }
      let localizations: [String: Localization]?
    }
    let sourceLanguage: String
    let strings: [String: Entry]
  }

  @Test("Every string of a catalog has a German translation", arguments: ["BasaltUI", "BasaltApp"])
  func germanIsComplete(target: String) throws {
    let path = "../../Sources/\(target)/Resources/Localizable.xcstrings"
    let url = URL(filePath: path, relativeTo: URL(filePath: #filePath))
    let catalog = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url))
    #expect(catalog.sourceLanguage == "en")
    #expect(!catalog.strings.isEmpty)
    for (key, entry) in catalog.strings {
      #expect(entry.localizations?["de"]?.stringUnit.state == "translated", "\(key) has no German")
    }
  }
}
