import XCTest
@testable import BeerParty

@MainActor
final class OwnLocationUploadTests: XCTestCase {

  private func isAllowed(
    sharesLocation: Bool = true,
    hasEndedSharing: Bool = false,
    isPausedAfterHome: Bool = false,
    continuesLiveUpdates: Bool = true,
    isLeavingLobby: Bool = false
  ) -> Bool {
    OwnLocationUpload.isAllowed(
      sharesLocation: sharesLocation,
      hasEndedSharing: hasEndedSharing,
      isPausedAfterHome: isPausedAfterHome,
      continuesLiveUpdates: continuesLiveUpdates,
      isLeavingLobby: isLeavingLobby
    )
  }

  func testSharingInALiveLobbyUploads() {
    XCTAssertTrue(isAllowed())
  }

  // The point of S16: no position is written while the member's rows are
  // being deleted.
  func testNothingIsUploadedWhileLeaving() {
    XCTAssertFalse(isAllowed(isLeavingLobby: true))
  }

  func testNothingIsUploadedWithTheSwitchOff() {
    XCTAssertFalse(isAllowed(sharesLocation: false))
  }

  func testNothingIsUploadedOnceSharingHasEnded() {
    XCTAssertFalse(isAllowed(hasEndedSharing: true))
  }

  func testNothingIsUploadedAfterMadeItHome() {
    XCTAssertFalse(isAllowed(isPausedAfterHome: true))
  }

  func testNothingIsUploadedOnceTheLobbyIsOver() {
    XCTAssertFalse(isAllowed(continuesLiveUpdates: false))
  }

  // Leaving that failed: the flag is taken back and sharing goes on.
  func testUploadsAgainWhenLeavingFailed() {
    XCTAssertFalse(isAllowed(isLeavingLobby: true))
    XCTAssertTrue(isAllowed(isLeavingLobby: false))
  }
}
