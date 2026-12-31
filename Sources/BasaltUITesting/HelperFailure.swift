/// What a test helper of this module noticed. The helpers throw it, so a test fails with the sentence, and they need neither
/// Testing nor XCTest, which a snapshot build must not link.
public struct HelperFailure: Error, Equatable, CustomStringConvertible {
  public let description: String

  init(_ description: String) {
    self.description = description
  }
}
