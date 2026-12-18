import XCTest
@testable import BeerParty

@MainActor
final class QuickAddActivityPlanTests: XCTestCase {
  private let lobbyA = UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001")!
  private let lobbyB = UUID(uuidString: "BBBBBBBB-0000-0000-0000-000000000002")!

  func testNothingIsPlannedWhenLiveActivitiesAreSwitchedOff() {
    XCTAssertNil(QuickAddActivityPlan.plan(
      activitiesAllowed: false,
      listed: [],
      lobbyID: lobbyA
    ))
    // Nothing is ended either.
    XCTAssertNil(QuickAddActivityPlan.plan(
      activitiesAllowed: false,
      listed: [.live(lobbyB.uuidString)],
      lobbyID: lobbyA
    ))
  }

  func testANewActivityIsStartedWhenNoneRuns() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(activitiesAllowed: true, listed: [], lobbyID: lobbyA),
      QuickAddActivityPlan(end: [], update: nil)
    )
  }

  func testTheLobbysOwnActivityIsReused() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyA.uuidString)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [], update: 0)
    )
  }

  func testAnotherLobbysActivityIsReplaced() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyB.uuidString)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: nil)
    )
  }

  func testOnlyTheOtherLobbysActivityIsEndedWhenBothRun() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyB.uuidString), .live(lobbyA.uuidString)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: 1)
    )
  }

  func testASecondActivityOfTheSameLobbyIsEnded() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyA.uuidString), .live(lobbyA.uuidString)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [1], update: 0)
    )
  }

  func testCapitalsInTheStoredIdDoNotMatter() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyA.uuidString.lowercased())],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [], update: 0)
    )
  }

  func testAnIdThatIsNoIdCountsAsAnotherLobby() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(""), .live("not-an-id")],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0, 1], update: nil)
    )
  }

  // B43: iOS ends an activity after eight hours and goes on listing it.
  func testButtonsThatIOSEndedAreTakenAwayAndNewOnesStarted() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.init(lobbyID: lobbyA.uuidString, state: .ended)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: nil)
    )
  }

  func testButtonsThatWereRemovedFromTheLockScreenAreNotBroughtUpToDate() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.init(lobbyID: lobbyA.uuidString, state: .dismissed)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: nil)
    )
  }

  func testTheLiveOneIsKeptWhenAnEndedOneOfTheSameLobbyIsStillListed() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.init(lobbyID: lobbyA.uuidString, state: .ended), .live(lobbyA.uuidString)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0], update: 1)
    )
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [.live(lobbyA.uuidString), .init(lobbyID: lobbyA.uuidString, state: .ended)],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [1], update: 0)
    )
  }

  func testAnotherLobbysEndedButtonsAreTakenAwayToo() {
    XCTAssertEqual(
      QuickAddActivityPlan.plan(
        activitiesAllowed: true,
        listed: [
          .init(lobbyID: lobbyB.uuidString, state: .ended),
          .init(lobbyID: lobbyA.uuidString, state: .dismissed),
        ],
        lobbyID: lobbyA
      ),
      QuickAddActivityPlan(end: [0, 1], update: nil)
    )
  }

  func testEndedButtonsStayWhenLiveActivitiesAreSwitchedOff() {
    XCTAssertNil(QuickAddActivityPlan.plan(
      activitiesAllowed: false,
      listed: [.init(lobbyID: lobbyA.uuidString, state: .ended)],
      lobbyID: lobbyA
    ))
  }

  func testALobbyMayOnlyEndItsOwnButtons() {
    XCTAssertTrue(QuickAddActivityPlan.mayEnd(savedLobbyID: lobbyA, onBehalfOf: lobbyA))
    XCTAssertFalse(QuickAddActivityPlan.mayEnd(savedLobbyID: lobbyB, onBehalfOf: lobbyA))
  }

  func testButtonsWithoutASavedLobbyMayBeEnded() {
    XCTAssertTrue(QuickAddActivityPlan.mayEnd(savedLobbyID: nil, onBehalfOf: lobbyA))
  }
}
