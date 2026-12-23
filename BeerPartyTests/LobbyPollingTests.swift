import XCTest
@testable import BeerParty

@MainActor
final class LobbyPollingTests: XCTestCase {

  private let closedAt = Date(timeIntervalSince1970: 1_800_000_000)

  private func continues(isActive: Bool = false, closedAt: Date?, hoursLater: Double) -> Bool {
    LobbyPolling.liveUpdatesContinue(
      isLobbyActive: isActive,
      closedAt: closedAt,
      now: self.closedAt.addingTimeInterval(hoursLater * 3600)
    )
  }

  private func polls(
    isActive: Bool = false,
    closedAt: Date?,
    openMotion: Bool = false,
    hoursLater: Double
  ) -> Bool {
    LobbyPolling.shouldPollStatusAndMotions(
      isLobbyActive: isActive,
      closedAt: closedAt,
      hasMotionOpenForVoting: openMotion,
      now: self.closedAt.addingTimeInterval(hoursLater * 3600)
    )
  }

  // MARK: live updates

  func testAnOpenLobbyAlwaysHasLiveUpdates() {
    XCTAssertTrue(continues(isActive: true, closedAt: nil, hoursLater: 0))
    XCTAssertTrue(continues(isActive: true, closedAt: closedAt, hoursLater: 30))
  }

  func testLiveUpdatesRunForFiveHoursAfterClosing() {
    XCTAssertTrue(continues(closedAt: closedAt, hoursLater: 0))
    XCTAssertTrue(continues(closedAt: closedAt, hoursLater: 4.99))
    XCTAssertFalse(continues(closedAt: closedAt, hoursLater: 5))
    XCTAssertFalse(continues(closedAt: closedAt, hoursLater: 24 * 7))
  }

  // A closing time slightly ahead of this phone's clock still counts as "just closed".
  func testAClosingTimeAheadOfThisPhonesClockKeepsLiveUpdates() {
    XCTAssertTrue(continues(closedAt: closedAt, hoursLater: -0.01))
  }

  // After the 24-hour auto-close there is no closing note, so no closing time.
  func testAClosedLobbyWithoutAClosingTimeHasNoLiveUpdates() {
    XCTAssertFalse(continues(closedAt: nil, hoursLater: 0))
  }

  // The window is the one "Made it home" uses: the two must not drift apart.
  func testTheWindowIsTheSameAsForMadeItHome() {
    for hours in [0, 1, 4.99, 5, 5.01, 48] {
      let now = closedAt.addingTimeInterval(hours * 3600)
      XCTAssertEqual(
        LobbyPolling.liveUpdatesContinue(isLobbyActive: false, closedAt: closedAt, now: now),
        MadeItHomeWindow.canSend(isLobbyActive: false, closedAt: closedAt, now: now),
        "\(hours) hours after closing"
      )
    }
  }

  // MARK: status and motions

  func testAnOpenLobbyIsPolled() {
    XCTAssertTrue(polls(isActive: true, closedAt: nil, hoursLater: 0))
  }

  func testAJustClosedLobbyIsStillPolled() {
    XCTAssertTrue(polls(closedAt: closedAt, hoursLater: 1))
  }

  // The case of the backlog item: last week's lobby, opened from "Your Lobbies".
  func testALobbyThatClosedDaysAgoIsNotPolled() {
    XCTAssertFalse(polls(closedAt: closedAt, hoursLater: 24 * 7))
    XCTAssertFalse(polls(closedAt: nil, hoursLater: 0))
  }

  // A motion nobody decided before the lobby went quiet still gets its result.
  func testAnOldLobbyWithAMotionStillOpenIsPolledUntilItIsDecided() {
    XCTAssertTrue(polls(closedAt: closedAt, openMotion: true, hoursLater: 24 * 7))
    XCTAssertTrue(polls(closedAt: nil, openMotion: true, hoursLater: 0))
    XCTAssertFalse(polls(closedAt: closedAt, openMotion: false, hoursLater: 24 * 7))
  }

  // MARK: behind the lock screen (Q19)

  private func allowed(inBackground: Bool, quickAdd: Bool) -> Set<LobbyPolling.Refresh> {
    Set(LobbyPolling.Refresh.allCases.filter {
      LobbyPolling.mayRun($0, isInBackground: inBackground, isQuickAddOn: quickAdd)
    })
  }

  func testInTheForegroundEveryRefreshRuns() {
    let all = Set(LobbyPolling.Refresh.allCases)
    XCTAssertEqual(allowed(inBackground: false, quickAdd: false), all)
    XCTAssertEqual(allowed(inBackground: false, quickAdd: true), all)
  }

  // The lobby closing ends the sharing; the own position is what the
  // background is kept running for.
  func testInTheBackgroundOnlyTheStatusAndTheOwnPositionRun() {
    XCTAssertEqual(allowed(inBackground: true, quickAdd: false), [.lobbyStatus, .ownPosition])
  }

  // The Lock Screen buttons show "Aye" and "Neigh" for an open motion.
  func testWithQuickAddOnTheMotionsAreReadInTheBackgroundToo() {
    XCTAssertEqual(allowed(inBackground: true, quickAdd: true), [.lobbyStatus, .ownPosition, .motions])
  }

  func testWhatWasLeftOutIsCaughtUpOnce() {
    XCTAssertEqual(
      LobbyPolling.catchUp(wasQuickAddOn: false),
      [.motions, .newDrinks, .memberPositions, .allDrinks, .roster, .ownBAC]
    )
  }

  // The motions were read all along.
  func testWithQuickAddOnTheMotionsAreNotCaughtUp() {
    XCTAssertEqual(
      LobbyPolling.catchUp(wasQuickAddOn: true),
      [.newDrinks, .memberPositions, .allDrinks, .roster, .ownBAC]
    )
  }

  // Nothing that ran in the background is asked for again, and everything
  // that did not run is, except the member ids (the roster has them).
  func testCatchUpAndBackgroundTogetherCoverEverything() {
    for quickAdd in [false, true] {
      let ran = allowed(inBackground: true, quickAdd: quickAdd)
      let caughtUp = Set(LobbyPolling.catchUp(wasQuickAddOn: quickAdd))
      XCTAssertTrue(ran.isDisjoint(with: caughtUp))
      XCTAssertEqual(ran.union(caughtUp).union([.memberIDs]), Set(LobbyPolling.Refresh.allCases))
    }
  }
}
