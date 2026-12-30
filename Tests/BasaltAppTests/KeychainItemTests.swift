import Foundation
import Security
import Testing

@testable import BasaltApp

struct KeychainItemTests {
  /// One item in memory. The real Keychain is never asked.
  private final class FakeKeychain: KeychainPort, @unchecked Sendable {
    var data: Data?
    var added: [CFString: Any] = [:]
    var queries: [[CFString: Any]] = []
    /// Answered by every call instead of the real outcome.
    var failure: OSStatus?
    /// What another writer saves between the update and the add.
    var racing: Data?

    func copy(_ query: [CFString: Any]) -> (OSStatus, Data?) {
      queries.append(query)
      if let failure { return (failure, nil) }
      return data.map { (errSecSuccess, $0) } ?? (errSecItemNotFound, nil)
    }

    func add(_ item: [CFString: Any]) -> OSStatus {
      if let failure { return failure }
      if let racing { data = racing }
      guard data == nil else { return errSecDuplicateItem }
      added = item
      data = item[kSecValueData] as? Data
      return errSecSuccess
    }

    func update(_ query: [CFString: Any], _ changes: [CFString: Any]) -> OSStatus {
      queries.append(query)
      if let failure { return failure }
      guard data != nil else { return errSecItemNotFound }
      data = changes[kSecValueData] as? Data
      return errSecSuccess
    }

    func delete(_ query: [CFString: Any]) -> OSStatus {
      queries.append(query)
      if let failure { return failure }
      guard data != nil else { return errSecItemNotFound }
      data = nil
      return errSecSuccess
    }
  }

  private let keychain = FakeKeychain()

  private func item(account: String? = nil, accessibility: KeychainItem.Accessibility? = nil) -> KeychainItem {
    KeychainItem(service: "example", account: account, accessibility: accessibility, keychain: keychain)
  }

  @Test("Save, read, save again, delete")
  func roundTrip() throws {
    #expect(try item().read() == nil)
    try item().save("one")
    #expect(try item().read() == "one")
    try item().save("two")
    #expect(try item().read() == "two")
    #expect(try item().delete())
    #expect(try item().read() == nil)
    #expect(try !item().delete())
  }

  @Test("A locked Keychain throws from every call, and is not \"nothing saved\"")
  func locked() throws {
    keychain.failure = errSecInteractionNotAllowed
    let locked = KeychainError(status: errSecInteractionNotAllowed)
    #expect(throws: locked) { try item().read() }
    #expect(throws: locked) { try item().save("x") }
    #expect(throws: locked) { try item().delete() }
    #expect(try #require(locked.errorDescription).isEmpty == false)
  }

  @Test("Bytes that are not UTF-8 throw")
  func badText() {
    keychain.data = Data([0xFF, 0xFE])
    #expect(throws: KeychainError(status: errSecDecode)) { try item().read() }
  }

  @Test("Another writer between the update and the add: the new value wins")
  func duplicateRace() throws {
    keychain.racing = Data("theirs".utf8)
    try item().save("ours")
    #expect(try item().read() == "ours")
  }

  @Test("Account and accessibility go where the Keychain wants them")
  func attributes() throws {
    try item(account: "me", accessibility: .afterFirstUnlock).save("x")
    #expect(keychain.added[kSecAttrAccount] as? String == "me")
    #expect(keychain.added[kSecAttrAccessible] as? String == kSecAttrAccessibleAfterFirstUnlock as String)
    #expect(keychain.queries.allSatisfy { $0[kSecAttrAccount] as? String == "me" && $0[kSecAttrAccessible] == nil })
    keychain.data = nil
    try item().save("x")
    #expect(keychain.added[kSecAttrAccount] == nil)
    #expect(keychain.added[kSecAttrAccessible] == nil)
  }
}
