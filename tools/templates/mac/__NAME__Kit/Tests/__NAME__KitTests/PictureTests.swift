import Foundation
import Testing
import __NAME__Kit

@testable import __NAME__Snapshots

@MainActor
struct PictureTests {
  @Test("Every window has a picture", arguments: AppWindow.allCases)
  func drawn(window: AppWindow) {
    #expect(!Pictures.of(window).isEmpty, "Pictures draws nothing for .\(window)")
  }

  @Test("Every scene of the app is a case of AppWindow, which is what the pictures go by")
  func scenes() throws {
    let app = URL(filePath: #filePath).appending(path: "../../../../App").standardizedFileURL
    let files = try FileManager.default.subpathsOfDirectory(atPath: app.path).filter { $0.hasSuffix(".swift") }
    let code = try files.map { try String(contentsOf: app.appending(path: $0), encoding: .utf8) }.joined()
    let scenes = code.matches(of: /\b(?:Window|WindowGroup|UtilityWindow|DocumentGroup|Settings)\s*[({]/).count
    let named = Set(code.matches(of: /\bid:\s*AppWindow\.(\w+)\.rawValue/).map { String($0.1) })
    #expect(scenes == named.count, "a scene in App/ takes no id from AppWindow")
    #expect(named.union(["popover"]) == Set(AppWindow.allCases.map(\.rawValue)))
  }
}
