import Foundation
import Testing

/// Reads the catalog itself: a command-line build may copy it without compiling it, so a lookup would prove nothing there.
struct LocalizationTests {
  private struct Catalog: Decodable {
    let sourceLanguage: String
    let strings: [String: Entry]
  }

  private struct Entry: Decodable {
    let localizations: [String: Localization]?
  }

  private struct Localization: Decodable {
    let stringUnit: Unit
  }

  private struct Unit: Decodable { let state: String }

  @Test("Every string of a catalog has a German translation", arguments: ["BasaltCore", "BasaltUI", "BasaltApp"])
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
