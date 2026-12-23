import XCTest
@testable import BeerParty

@MainActor
final class LobbyLifecycleTests: XCTestCase {

  func testAFreshScreenHasNothingRunningAndALobby() {
    let lifecycle = LobbyLifecycle()
    XCTAssertFalse(lifecycle.isActionRunning)
    XCTAssertFalse(lifecycle.isGone)
    XCTAssertFalse(lifecycle.isShowingGoneAlert)
    XCTAssertTrue(lifecycle.asksForStatus)
  }

  // MARK: closing, leaving, deleting

  func testTheButtonsAreOffWhileAnActionIsOnItsWay() {
    var lifecycle = LobbyLifecycle()
    lifecycle.beginAction()
    XCTAssertTrue(lifecycle.isActionRunning)
    lifecycle.finishAction()
    XCTAssertFalse(lifecycle.isActionRunning)
  }

  // A failed "Leave Lobby" can be tried again.
  func testAnActionCanRunAgainAfterItFinished() {
    var lifecycle = LobbyLifecycle()
    lifecycle.beginAction()
    lifecycle.finishAction()
    lifecycle.beginAction()
    XCTAssertTrue(lifecycle.isActionRunning)
  }

  // MARK: the host deleted the lobby

  func testTheFirstNoticeShowsTheAlertAndStopsTheStatusQuestion() {
    var lifecycle = LobbyLifecycle()
    XCTAssertTrue(lifecycle.lobbyIsGone())
    XCTAssertTrue(lifecycle.isGone)
    XCTAssertTrue(lifecycle.isShowingGoneAlert)
    XCTAssertFalse(lifecycle.asksForStatus)
  }

  // The status poll and a drink can both find the lobby gone.
  func testASecondNoticeDoesNothing() {
    var lifecycle = LobbyLifecycle()
    XCTAssertTrue(lifecycle.lobbyIsGone())
    XCTAssertFalse(lifecycle.lobbyIsGone())
    XCTAssertTrue(lifecycle.isGone)
  }

  // "OK" closes the alert; a late notice must not bring it back.
  func testTheAlertIsNotShownAgainAfterItWasConfirmed() {
    var lifecycle = LobbyLifecycle()
    _ = lifecycle.lobbyIsGone()
    lifecycle.isShowingGoneAlert = false
    XCTAssertFalse(lifecycle.lobbyIsGone())
    XCTAssertFalse(lifecycle.isShowingGoneAlert)
    XCTAssertFalse(lifecycle.asksForStatus)
  }

  // This phone deletes the lobby; the poll running at the same moment finds
  // it gone. "Deleted by its host" would be wrong, and the action closes
  // the screen itself.
  func testWhileThisPhoneDeletesOrLeavesNothingIsSaid() {
    var lifecycle = LobbyLifecycle()
    lifecycle.beginAction()
    XCTAssertFalse(lifecycle.lobbyIsGone())
    XCTAssertFalse(lifecycle.isGone)
    XCTAssertFalse(lifecycle.isShowingGoneAlert)
    XCTAssertTrue(lifecycle.asksForStatus)
  }

  // "Leave Lobby" failed, and afterwards the host deletes the lobby.
  func testAfterAnActionFinishedTheNoticeCountsAgain() {
    var lifecycle = LobbyLifecycle()
    lifecycle.beginAction()
    XCTAssertFalse(lifecycle.lobbyIsGone())
    lifecycle.finishAction()
    XCTAssertTrue(lifecycle.lobbyIsGone())
    XCTAssertTrue(lifecycle.isShowingGoneAlert)
  }

  // MARK: closing

  func testOnlyTheCreatorMayClose() {
    XCTAssertNil(LobbyLifecycle.closeRefusal(isCreator: true))
    XCTAssertEqual(
      LobbyLifecycle.closeRefusal(isCreator: false),
      "Only the lobby creator can close the lobby."
    )
  }
}
