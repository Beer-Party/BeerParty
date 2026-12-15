import XCTest
@testable import BeerParty

@MainActor
final class HubFailedLoadTests: XCTestCase {

  private let anna = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
  private let ben = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!

  // The point of B39: in the cellar bar the hub stays as it is.
  func testTheSameUserKeepsEverything() {
    XCTAssertEqual(
      HubFailedLoad.kept(shownUserID: anna, signedInUserID: anna),
      HubFailedLoad.Kept(userID: anna, keepsShownData: true)
    )
  }

  // The hub opens without a connection: nothing is shown yet, but the user
  // is known, so "Sign Out" and "Edit Profile" are there.
  func testTheFirstLoadTakesTheUserFromTheSignIn() {
    XCTAssertEqual(
      HubFailedLoad.kept(shownUserID: nil, signedInUserID: anna),
      HubFailedLoad.Kept(userID: anna, keepsShownData: true)
    )
  }

  func testAnotherUsersRowsDoNotStay() {
    XCTAssertEqual(
      HubFailedLoad.kept(shownUserID: anna, signedInUserID: ben),
      HubFailedLoad.Kept(userID: ben, keepsShownData: false)
    )
  }

  func testSignedOutKeepsNothing() {
    XCTAssertEqual(
      HubFailedLoad.kept(shownUserID: anna, signedInUserID: nil),
      HubFailedLoad.Kept(userID: nil, keepsShownData: false)
    )
    XCTAssertEqual(
      HubFailedLoad.kept(shownUserID: nil, signedInUserID: nil),
      HubFailedLoad.Kept(userID: nil, keepsShownData: false)
    )
  }
}
