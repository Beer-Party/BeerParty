import AuthenticationServices
import XCTest
@testable import BeerParty

@MainActor
final class GoogleSignInTests: XCTestCase {

  func testClosingTheSheetIsNotAFailure() {
    XCTAssertTrue(GoogleSignIn.isCancellation(ASWebAuthenticationSessionError(.canceledLogin)))
    // The same error as the system hands it over when it has passed through
    // other code: only the domain and the number are left.
    XCTAssertTrue(GoogleSignIn.isCancellation(
      NSError(domain: ASWebAuthenticationSessionError.errorDomain, code: 1)
    ))
  }

  func testACancelledTaskIsNotAFailure() {
    XCTAssertTrue(GoogleSignIn.isCancellation(CancellationError()))
  }

  func testOtherSheetErrorsAreFailures() {
    XCTAssertFalse(GoogleSignIn.isCancellation(
      ASWebAuthenticationSessionError(.presentationContextNotProvided)
    ))
    XCTAssertFalse(GoogleSignIn.isCancellation(
      ASWebAuthenticationSessionError(.presentationContextInvalid)
    ))
  }

  func testErrorsFromElsewhereAreFailures() {
    XCTAssertFalse(GoogleSignIn.isCancellation(URLError(.notConnectedToInternet)))
    XCTAssertFalse(GoogleSignIn.isCancellation(URLError(.cancelled)))
    // Number 1 of another domain is something else. Apple's own "cancelled"
    // belongs to Apple's button, not to this one.
    XCTAssertFalse(GoogleSignIn.isCancellation(NSError(domain: "SomeOtherDomain", code: 1)))
    XCTAssertFalse(GoogleSignIn.isCancellation(ASAuthorizationError(.canceled)))
  }
}
