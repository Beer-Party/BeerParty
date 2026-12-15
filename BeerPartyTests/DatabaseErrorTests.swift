import XCTest
@testable import BeerParty

@MainActor
final class DatabaseErrorTests: XCTestCase {

  func testTheCodeForASecondRowWithTheSameValueIsAUniqueViolation() {
    XCTAssertTrue(DatabaseError.isUniqueViolation(code: "23505"))
  }

  func testOtherCodesAreNot() {
    // Refused by a row level security rule, a check, a missing row.
    XCTAssertFalse(DatabaseError.isUniqueViolation(code: "42501"))
    XCTAssertFalse(DatabaseError.isUniqueViolation(code: "23514"))
    XCTAssertFalse(DatabaseError.isUniqueViolation(code: "PGRST116"))
    XCTAssertFalse(DatabaseError.isUniqueViolation(code: ""))
    XCTAssertFalse(DatabaseError.isUniqueViolation(code: nil))
  }

  // A request that never arrived says nothing about the code. (The server's
  // own answer is a type of the Supabase package, which the tests do not
  // link; its code goes through the function tested above.)
  func testAnErrorThatIsNotTheServersAnswerIsNot() {
    XCTAssertFalse(DatabaseError.isUniqueViolation(URLError(.notConnectedToInternet)))
    XCTAssertFalse(DatabaseError.isUniqueViolation(URLError(.timedOut)))
    XCTAssertFalse(DatabaseError.isUniqueViolation(CancellationError()))
    XCTAssertFalse(DatabaseError.isUniqueViolation(NSError(domain: "PostgrestError", code: 23505)))
  }
}
