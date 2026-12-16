import XCTest
@testable import BeerParty

@MainActor
final class LobbyMotionListTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)
  private let lobbyID = UUID()

  private func motion(
    _ target: String = "the kebab place",
    status: MotionStatus = .active,
    passed: Bool? = nil,
    createdMinutesAgo: Double = 5,
    targetInMinutes: Double = 10,
    notified: Bool = false
  ) -> LobbyMotion {
    LobbyMotion(
      id: UUID(),
      lobbyId: lobbyID,
      createdBy: UUID(),
      proposerNickname: "Ada",
      targetText: target,
      delayMinutes: 15,
      createdAt: now.addingTimeInterval(-createdMinutesAgo * 60),
      targetAt: now.addingTimeInterval(targetInMinutes * 60),
      votingClosesAt: now.addingTimeInterval(300),
      status: status,
      passed: passed,
      resolvedAt: status == .closed ? now.addingTimeInterval(-30) : nil,
      notifiedAt: notified ? now.addingTimeInterval(-10) : nil,
      votes: []
    )
  }

  private func list(_ motions: [LobbyMotion]) -> LobbyMotionList {
    var list = LobbyMotionList()
    list.replace(with: motions)
    return list
  }

  // MARK: the list

  func testAtFirstThereIsNothing() {
    let list = LobbyMotionList()
    XCTAssertTrue(list.all.isEmpty)
    XCTAssertNil(list.active)
    XCTAssertTrue(list.past.isEmpty)
    XCTAssertFalse(list.isRefreshing)
    XCTAssertNil(list.voteInFlightID)
  }

  func testTheOpenMotionIsActiveAndTheDecidedOnesArePast() {
    let open = motion("Bar Nine")
    let passed = motion("Home", status: .closed, passed: true)
    let failed = motion("The lake", status: .closed, passed: false)
    let motions = list([passed, open, failed])

    XCTAssertEqual(motions.active?.id, open.id)
    XCTAssertEqual(motions.past.map(\.id), [passed.id, failed.id])
  }

  func testOfTwoOpenMotionsTheNewerIsActive() {
    let older = motion("Bar Nine", createdMinutesAgo: 8)
    let newer = motion("Home", createdMinutesAgo: 1)

    XCTAssertEqual(list([older, newer]).active?.id, newer.id)
    XCTAssertEqual(list([newer, older]).active?.id, newer.id)
  }

  func testWithoutAnOpenMotionNoneIsActive() {
    XCTAssertNil(list([motion(status: .closed, passed: true)]).active)
  }

  func testANewReadReplacesTheList() {
    let first = motion("Bar Nine")
    var motions = list([first])
    let second = motion("Home", status: .closed, passed: false)
    motions.replace(with: [second])

    XCTAssertEqual(motions.all.map(\.id), [second.id])
    XCTAssertNil(motions.active)
  }

  func testTargetTextIsLookedUpByMotion() {
    let open = motion("Bar Nine")
    let motions = list([open, motion("Home", status: .closed, passed: true)])

    XCTAssertEqual(motions.targetText(of: open.id), "Bar Nine")
    XCTAssertNil(motions.targetText(of: UUID()))
  }

  // MARK: reading again

  func testASecondReadWaitsForTheFirst() {
    var motions = LobbyMotionList()

    XCTAssertTrue(motions.beginRefresh())
    XCTAssertTrue(motions.isRefreshing)
    XCTAssertFalse(motions.beginRefresh())

    motions.finishRefresh()
    XCTAssertFalse(motions.isRefreshing)
    XCTAssertTrue(motions.beginRefresh())
  }

  func testAForcedReadStartsWhileAnotherIsRunning() {
    var motions = LobbyMotionList()
    XCTAssertTrue(motions.beginRefresh())

    XCTAssertTrue(motions.beginRefresh(force: true))
    XCTAssertTrue(motions.isRefreshing)
  }

  // MARK: voting

  func testAVoteMarksItsMotionUntilItIsFinished() {
    let open = motion()
    var motions = list([open])

    motions.beginVote(on: open.id)
    XCTAssertEqual(motions.voteInFlightID, open.id)

    // The reload after the vote does not end the mark.
    motions.replace(with: [open])
    XCTAssertEqual(motions.voteInFlightID, open.id)

    motions.finishVote()
    XCTAssertNil(motions.voteInFlightID)
  }

  // MARK: announcing

  func testAPassedMotionWhoseTimeHasComeIsDue() {
    let due = motion("Bar Nine", status: .closed, passed: true, targetInMinutes: -1)
    let result = LobbyMotionList.dueForAnnouncement(in: [due], now: now)

    XCTAssertEqual(result.map(\.id), [due.id])
  }

  func testWhatIsNotDueIsLeftOut() {
    let early = motion(status: .closed, passed: true, targetInMinutes: 5)
    let failed = motion(status: .closed, passed: false, targetInMinutes: -1)
    let announced = motion(status: .closed, passed: true, targetInMinutes: -1, notified: true)
    let stillOpen = motion(status: .active, passed: nil, targetInMinutes: -1)
    // The server never sends this; an open motion is not announced whatever it says.
    let openButPassed = motion(status: .active, passed: true, targetInMinutes: -1)

    let result = LobbyMotionList.dueForAnnouncement(
      in: [early, failed, announced, stillOpen, openButPassed],
      now: now
    )

    XCTAssertTrue(result.isEmpty)
  }

  func testSeveralDueMotionsKeepTheirOrder() {
    let first = motion("Bar Nine", status: .closed, passed: true, targetInMinutes: -20)
    let between = motion("The lake", status: .closed, passed: false, targetInMinutes: -10)
    let second = motion("Home", status: .closed, passed: true, targetInMinutes: 0)

    let result = LobbyMotionList.dueForAnnouncement(in: [first, between, second], now: now)

    XCTAssertEqual(result.map(\.id), [first.id, second.id])
  }
}
