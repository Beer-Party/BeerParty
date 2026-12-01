import XCTest
@testable import BeerParty

@MainActor
final class SignedInAccountTests: XCTestCase {

  func testShowsTheAddress() {
    XCTAssertEqual(
      SignedInAccount.line(email: "anna@example.com"),
      "You are signed in as anna@example.com."
    )
  }

  func testTrimsTheAddress() {
    XCTAssertEqual(
      SignedInAccount.line(email: "  anna@example.com\n"),
      "You are signed in as anna@example.com."
    )
  }

  func testAppleRelayAddressIsNotShown() {
    let line = SignedInAccount.line(email: "x7k2m9qd4f@privaterelay.appleid.com")
    XCTAssertEqual(line, "You are signed in with Apple (your email is hidden).")
    XCTAssertFalse(line.contains("x7k2m9qd4f"))
  }

  func testAppleRelayIsRecognisedWhateverTheCase() {
    XCTAssertTrue(SignedInAccount.isAppleRelay("abc@PrivateRelay.AppleID.com"))
    XCTAssertTrue(SignedInAccount.isAppleRelay("abc@privaterelay.appleid.com"))
  }

  func testOrdinaryAddressesAreNotTakenForARelay() {
    XCTAssertFalse(SignedInAccount.isAppleRelay("anna@example.com"))
    XCTAssertFalse(SignedInAccount.isAppleRelay("anna@icloud.com"))
    // The domain must be the whole part after the "@".
    XCTAssertFalse(SignedInAccount.isAppleRelay("anna@notprivaterelay.appleid.com"))
    XCTAssertFalse(SignedInAccount.isAppleRelay("privaterelay.appleid.com@example.com"))
  }

  func testNoAddress() {
    XCTAssertEqual(SignedInAccount.line(email: nil), "You are signed in.")
    XCTAssertEqual(SignedInAccount.line(email: ""), "You are signed in.")
    XCTAssertEqual(SignedInAccount.line(email: "   "), "You are signed in.")
  }
}
