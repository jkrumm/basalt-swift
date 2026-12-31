// The lock guards every access to count.
final class Counter: @unchecked Sendable {
  private let lock = NSLock()
  private var count = 0
}
