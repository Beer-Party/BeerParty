import XCTest
@testable import BeerParty

@MainActor
final class QuickAddActivityPlanTests: XCTestCase {
  private let lobbyA = UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001")!
  private let lobbyB = UUID(uuidString: "BBBBBBBB-0000-0000-0000-000000000002")!

  func testNothingIsPlannedWhenLiveActivitiesAreSwitchedOff() {
    XCTAssertNil(QuickAddActivityPlan.plan(
      activitiesAllowed: false,
      runningLobbyIDs: [],
      lobbyID: lobbyA
    ))
    // Nothing is ended either.
    XCTAssertNil(QuickAddActivityPlan.plan(
      activitiesAllowed: false,
      runningLobbyIDs: [lobbyB.uuidString],
      lobbyID: lobbyA
    ))
  }

  func testANewActivityIsStartedWhenNoneRuns() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(activitiesAllowed: true, runningLobbyIDs: [], lobbyID: lobbyA),
      QuickAddActivityPlan(end: [], update: nil)
    )
  }

  func testTheLobbysOwnActivityIsReused() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: [lobbyA.uuidString],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [], update: 0)
    )
  }

  func testAnotherLobbysActivityIsReplaced() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: [lobbyB.uuidString],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: nil)
    )
  }

  func testOnlyTheOtherLobbysActivityIsEndedWhenBothRun() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: [lobbyB.uuidString, lobbyA.uuidString],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: 1)
    )
  }

  func testASecondActivityOfTheSameLobbyIsEnded() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: [lobbyA.uuidString, lobbyA.uuidString],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [1], update: 0)
    )
  }

  func testCapitalsInTheStoredIdDoNotMatter() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: [lobbyA.uuidString.lowercased()],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [], update: 0)
    )
  }

  func testAnIdThatIsNoIdCountsAsAnotherLobby() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        runningLobbyIDs: ["", "not-an-id"],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0, 1], update: nil)
    )
  }

  func testALobbyMayOnlyEndItsOwnButtons() {
    XCTAssertTrue(QuickAddActivityPlan.mayEnd(savedLobbyID: lobbyA, onBehalfOf: lobbyA))
    XCTAssertFalse(QuickAddActivityPlan.mayEnd(savedLobbyID: lobbyB, onBehalfOf: lobbyA))
  }

  func testButtonsWithoutASavedLobbyMayBeEnded() {
    XCTAssertTrue(QuickAddActivityPlan.mayEnd(savedLobbyID: nil, onBehalfOf: lobbyA))
  }
}
