import Foundation
import __NAME__Kit

/// User defaults of one test, removed again after it.
@MainActor
func withSession<Result>(_ body: (Session) async throws -> Result) async throws -> Result {
  let suite = "test-\(UUID().uuidString)"
  guard let defaults = UserDefaults(suiteName: suite) else { throw CocoaError(.featureUnsupported) }
  defer { defaults.removePersistentDomain(forName: suite) }
  return try await body(Session(defaults: defaults))
}
