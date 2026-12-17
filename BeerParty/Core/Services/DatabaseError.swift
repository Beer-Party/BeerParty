import Foundation
import Supabase

/// What the database meant when it refused a request. No UI.
enum DatabaseError {
  /// Postgres's code for "this would be the second row with that value",
  /// for example a second open lobby with the same invite code.
  static let uniqueViolationCode = "23505"

  static func isUniqueViolation(code: String?) -> Bool {
    code == uniqueViolationCode
  }

  /// True when `error` is the server's answer to a row that a unique rule
  /// refused. A request that did not get through (offline, timeout) is not.
  static func isUniqueViolation(_ error: Error) -> Bool {
    isUniqueViolation(code: (error as? PostgrestError)?.code)
  }
}
