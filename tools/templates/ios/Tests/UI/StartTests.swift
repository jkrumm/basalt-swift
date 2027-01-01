import XCTest

final class StartTests: XCTestCase {
  @MainActor
  func testTheAppOpensAnItemPassesTheAuditAndComesBackToIt() throws {
    continueAfterFailure = false
    let app = XCUIApplication()
    // An earlier run may have left an item open. An argument covers the saved value for this start alone.
    app.launchArguments = ["-session.selection", "none"]
    app.launch()
    // A row of an item that was never renamed has the same name.
    let add = app.navigationBars.buttons["New item"]
    XCTAssertTrue(add.waitForExistence(timeout: 30))
    try audit(app)

    add.tap()
    let title = app.textFields["Title"]
    XCTAssertTrue(title.waitForExistence(timeout: 10), "a new item did not open")
    try audit(app)

    app.terminate()
    app.launchArguments = []
    app.launch()
    XCTAssertTrue(title.waitForExistence(timeout: 30), "the open item did not come back after a restart")

    // A start from a link whose item is gone says so, and the open item is still there behind it.
    app.terminate()
    app.open(try XCTUnwrap(URL(string: "__SCHEME__://item/\(UUID())")))
    let alert = app.alerts["The item of this link is not here."]
    XCTAssertTrue(alert.waitForExistence(timeout: 30), "a link to an item that is gone said nothing")
    alert.buttons["OK"].tap()
    XCTAssertTrue(title.waitForExistence(timeout: 10), "the open item did not come back after a link that is broken")
  }

  /// Runs Apple's audit. What it finds is a failure of the test. It throws when it could not run: right after the first
  /// start of a new app its service may not know the app yet, so that one error is tried again for a while.
  @MainActor
  private func audit(_ app: XCUIApplication, patience: TimeInterval = 30) throws {
    let deadline = Date.now.addingTimeInterval(patience)
    while true {
      do {
        return try app.performAccessibilityAudit()
      } catch {
        let reason = error as NSError
        let isUnknownApp = reason.domain == "com.apple.accessibilityAudit" && reason.code == -902
        guard isUnknownApp, Date.now < deadline else { throw error }
        print("audit: \(reason.localizedDescription), trying again")
        Thread.sleep(forTimeInterval: 1)
      }
    }
  }
}
