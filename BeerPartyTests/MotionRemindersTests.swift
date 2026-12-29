import XCTest
@testable import BeerParty

@MainActor
final class MotionRemindersTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)
  private let lobbyID = UUID()
  private let otherLobbyID = UUID()

  private func motion(
    _ target: String = "the kebab place",
    id: UUID = UUID(),
    status: MotionStatus = .closed,
    passed: Bool? = true,
    targetInSeconds: Double = 600
  ) -> LobbyMotion {
    LobbyMotion(
      id: id,
      lobbyId: lobbyID,
      createdBy: UUID(),
      proposerNickname: "Ada",
      targetText: target,
      delayMinutes: 15,
      createdAt: now.addingTimeInterval(-300),
      targetAt: now.addingTimeInterval(targetInSeconds),
      votingClosesAt: now.addingTimeInterval(-60),
      status: status,
      passed: passed,
      resolvedAt: status == .closed ? now.addingTimeInterval(-30) : nil,
      notifiedAt: nil,
      votes: []
    )
  }

  private func plan(
    _ motions: [LobbyMotion],
    isLobbyActive: Bool = true,
    planned: [String] = []
  ) -> MotionReminders.Plan {
    MotionReminders.plan(
      motions: motions,
      lobbyID: lobbyID,
      lobbyName: "Friday",
      isLobbyActive: isLobbyActive,
      plannedIdentifiers: planned,
      now: now
    )
  }

  private func name(_ motion: LobbyMotion) -> String {
    MotionReminders.identifier(lobbyID: lobbyID, motionID: motion.id)
  }

  // MARK: - Names

  func testANameHoldsTheLobbyAndTheMotion() {
    let motionID = UUID()
    let identifier = MotionReminders.identifier(lobbyID: lobbyID, motionID: motionID)

    XCTAssertTrue(identifier.hasPrefix(MotionReminders.identifierPrefix))
    XCTAssertTrue(identifier.hasPrefix(MotionReminders.lobbyPrefix(lobbyID: lobbyID)))
    XCTAssertTrue(identifier.hasSuffix(motionID.uuidString.lowercased()))
    XCTAssertNotEqual(
      identifier,
      MotionReminders.identifier(lobbyID: otherLobbyID, motionID: motionID)
    )
  }

  // MARK: - What to plan

  func testAPassedMotionWhoseTimeIsAheadIsPlanned() {
    let passed = motion("the kebab place", targetInSeconds: 600)

    let result = plan([passed])

    XCTAssertEqual(result.toPlan.count, 1)
    XCTAssertEqual(result.toPlan.first?.identifier, name(passed))
    XCTAssertEqual(result.toPlan.first?.fireAt, now.addingTimeInterval(600))
    XCTAssertEqual(result.toPlan.first?.title, "Friday")
    XCTAssertEqual(result.toPlan.first?.body, "Motion time: Head towards the kebab place.")
    XCTAssertTrue(result.toCancel.isEmpty)
  }

  func testTheWordsAreTheOnesOfTheBanner() {
    let result = plan([motion("Zum Bären")])

    XCTAssertEqual(
      result.toPlan.first?.body,
      LobbyAnnouncement.motionDue(target: "Zum Bären").message
    )
  }

  func testAMotionStillOpenForVotingIsNotPlanned() {
    XCTAssertTrue(plan([motion(status: .active, passed: nil)]).isEmpty)
  }

  func testAMotionThatFailedIsNotPlanned() {
    XCTAssertTrue(plan([motion(passed: false)]).isEmpty)
  }

  func testADecidedMotionWithoutAResultIsNotPlanned() {
    XCTAssertTrue(plan([motion(passed: nil)]).isEmpty)
  }

  func testAMotionWhoseTimeHasComeIsNotPlanned() {
    XCTAssertTrue(plan([motion(targetInSeconds: -1)]).isEmpty)
    XCTAssertTrue(plan([motion(targetInSeconds: 0)]).isEmpty)
  }

  func testAMotionDueWithinSecondsIsLeftToTheBanner() {
    XCTAssertTrue(plan([motion(targetInSeconds: MotionReminders.shortestLead - 1)]).isEmpty)
    XCTAssertEqual(plan([motion(targetInSeconds: MotionReminders.shortestLead)]).toPlan.count, 1)
  }

  func testAMotionAlreadyPlannedIsNotPlannedAgain() {
    let passed = motion()

    let result = plan([passed], planned: [name(passed)])

    XCTAssertTrue(result.isEmpty)
  }

  func testOnlyTheNewOneOfTwoIsPlanned() {
    let earlier = motion("the park")
    let later = motion("the kebab place", targetInSeconds: 1_200)

    let result = plan([earlier, later], planned: [name(earlier)])

    XCTAssertEqual(result.toPlan.map(\.identifier), [name(later)])
    XCTAssertTrue(result.toCancel.isEmpty)
  }

  // MARK: - What to take back

  func testAPlannedMotionThatIsGoneIsTakenBack() {
    let gone = motion()

    let result = plan([], planned: [name(gone)])

    XCTAssertTrue(result.toPlan.isEmpty)
    XCTAssertEqual(result.toCancel, [name(gone)])
  }

  func testAClosedLobbyPlansNothingAndTakesBackWhatWasPlanned() {
    let passed = motion()

    let fresh = plan([passed], isLobbyActive: false)
    XCTAssertTrue(fresh.isEmpty)

    let planned = plan([passed], isLobbyActive: false, planned: [name(passed)])
    XCTAssertTrue(planned.toPlan.isEmpty)
    XCTAssertEqual(planned.toCancel, [name(passed)])
  }

  func testOtherLobbiesAndOtherNotificationsAreLeftAlone() {
    let other = MotionReminders.identifier(lobbyID: otherLobbyID, motionID: UUID())

    let result = plan([], planned: [other, "something-else", ""])

    XCTAssertTrue(result.isEmpty)
  }

  func testAPlannedMotionWhoseTimeHasComeIsTakenBackIfStillWaiting() {
    // iOS removes a delivered notification from the waiting ones itself;
    // should one still be listed, it is not wanted any more.
    let due = motion(targetInSeconds: -5)

    XCTAssertEqual(plan([due], planned: [name(due)]).toCancel, [name(due)])
  }

  // MARK: - Leaving, deleting, signing out

  func testTheNamesOfOneLobby() {
    let own = MotionReminders.identifier(lobbyID: lobbyID, motionID: UUID())
    let other = MotionReminders.identifier(lobbyID: otherLobbyID, motionID: UUID())

    XCTAssertEqual(
      MotionReminders.identifiers(ofLobby: lobbyID, in: [other, own, "something-else"]),
      [own]
    )
  }

  func testTheNamesOfAllLobbies() {
    let own = MotionReminders.identifier(lobbyID: lobbyID, motionID: UUID())
    let other = MotionReminders.identifier(lobbyID: otherLobbyID, motionID: UUID())

    XCTAssertEqual(
      MotionReminders.allIdentifiers(in: [other, "something-else", own]),
      [other, own]
    )
  }

  // MARK: - The title

  func testTheTitleIsTheLobbysName() {
    XCTAssertEqual(MotionReminders.title(lobbyName: "  Friday "), "Friday")
  }

  func testALobbyWithoutANameIsCalledByTheApps() {
    XCTAssertEqual(MotionReminders.title(lobbyName: "   "), "BeerParty")
  }
}
