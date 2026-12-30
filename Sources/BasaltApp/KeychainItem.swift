import Foundation
import Security

/// One secret text in the Keychain, as a generic password.
///
/// Without an account the item is every generic password of the service, so give the service one item only.
public struct KeychainItem: Sendable {
  /// When the item can be read. The names are those of `kSecAttrAccessible`.
  public enum Accessibility: Sendable {
    case whenUnlocked, whenUnlockedThisDeviceOnly, afterFirstUnlock, afterFirstUnlockThisDeviceOnly

    var value: CFString {
      switch self {
      case .whenUnlocked: kSecAttrAccessibleWhenUnlocked
      case .whenUnlockedThisDeviceOnly: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
      case .afterFirstUnlock: kSecAttrAccessibleAfterFirstUnlock
      case .afterFirstUnlockThisDeviceOnly: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
      }
    }
  }

  private let service: String
  private let account: String?
  private let accessibility: Accessibility?
  private let keychain: any KeychainPort

  /// - Parameter accessibility: set when the item is first saved; an item that exists keeps its own. `nil` is the
  ///   system's default. A Mac app's items are in the login Keychain, which goes by its own lock instead.
  public init(service: String, account: String? = nil, accessibility: Accessibility? = nil) {
    self.init(service: service, account: account, accessibility: accessibility, keychain: SystemKeychain())
  }

  init(service: String, account: String?, accessibility: Accessibility?, keychain: any KeychainPort) {
    self.service = service
    self.account = account
    self.accessibility = accessibility
    self.keychain = keychain
  }

  /// The saved text, or `nil` when there is none. Everything else throws, a locked Keychain too: it does not mean that
  /// nothing was saved.
  public func read() throws(KeychainError) -> String? {
    var query = identity
    query[kSecReturnData] = true
    query[kSecMatchLimit] = kSecMatchLimitOne
    let (status, data) = keychain.copy(query)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
    guard let data, let text = String(data: data, encoding: .utf8) else { throw KeychainError(status: errSecDecode) }
    return text
  }

  /// Saves the text over the one that is there, or as a new item.
  public func save(_ text: String) throws(KeychainError) {
    let data = Data(text.utf8)
    if try update(data) { return }
    var item = identity
    item[kSecValueData] = data
    if let accessibility { item[kSecAttrAccessible] = accessibility.value }
    let status = keychain.add(item)
    if status == errSecSuccess { return }
    // Someone else added it between the update and the add: update once more.
    guard status == errSecDuplicateItem, try update(data) else { throw KeychainError(status: status) }
  }

  /// Deletes the item; `false` when there was none.
  @discardableResult
  public func delete() throws(KeychainError) -> Bool {
    let status = keychain.delete(identity)
    if status == errSecItemNotFound { return false }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
    return true
  }

  /// `false` when there is no item yet.
  private func update(_ data: Data) throws(KeychainError) -> Bool {
    let status = keychain.update(identity, [kSecValueData: data])
    if status == errSecItemNotFound { return false }
    guard status == errSecSuccess else { throw KeychainError(status: status) }
    return true
  }

  /// What finds the item. The accessibility is not part of it, or an item saved with another one would not be found.
  private var identity: [CFString: Any] {
    var query: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service]
    if let account { query[kSecAttrAccount] = account }
    return query
  }
}

/// A Keychain call that failed, with the system's own text for its status.
public struct KeychainError: LocalizedError, Equatable {
  public let status: OSStatus

  public init(status: OSStatus) {
    self.status = status
  }

  public var errorDescription: String? {
    SecCopyErrorMessageString(status, nil) as String?
      ?? String(
        localized: "Keychain error \(Int(status))", bundle: #bundle,
        comment: "A Keychain failure for which the system has no text, with its number")
  }
}

/// The four `SecItem` calls, so a test never touches the real Keychain.
protocol KeychainPort: Sendable {
  func copy(_ query: [CFString: Any]) -> (OSStatus, Data?)
  func add(_ item: [CFString: Any]) -> OSStatus
  func update(_ query: [CFString: Any], _ changes: [CFString: Any]) -> OSStatus
  func delete(_ query: [CFString: Any]) -> OSStatus
}

private struct SystemKeychain: KeychainPort {
  func copy(_ query: [CFString: Any]) -> (OSStatus, Data?) {
    var item: CFTypeRef?
    let status = SecItemCopyMatching(query as CFDictionary, &item)
    return (status, item as? Data)
  }

  func add(_ item: [CFString: Any]) -> OSStatus {
    SecItemAdd(item as CFDictionary, nil)
  }

  func update(_ query: [CFString: Any], _ changes: [CFString: Any]) -> OSStatus {
    SecItemUpdate(query as CFDictionary, changes as CFDictionary)
  }

  func delete(_ query: [CFString: Any]) -> OSStatus {
    SecItemDelete(query as CFDictionary)
  }
}
