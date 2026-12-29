import XCTest
@testable import BeerParty

@MainActor
final class LobbyQuickAddStateTests: XCTestCase {

  private let lobbyID = UUID()
  private let userID = UUID()
  private let spritz = QuickAddDrinkPreset(id: "custom", name: "Spritz", volumeMl: 200, abv: 8)
  private let cider = QuickAddDrinkPreset(id: "custom", name: "Cider", volumeMl: 500, abv: 4.5)

  func testAFreshScreenHasTheSwitchOffAndNothingToShow() {
    let state = LobbyQuickAddState()
    XCTAssertFalse(state.isEnabled)
    XCTAssertTrue(state.usesManualDrinkAsCustom)
    XCTAssertNil(state.customPreset)
    XCTAssertNil(state.accessToken)
    XCTAssertTrue(state.needsAccessToken)
  }

  // MARK: what was saved on this phone

  func testNothingSavedLeavesTheSwitchOff() {
    var state = LobbyQuickAddState()
    let ends = state.restore(
      savedPreset: nil, contextLobbyID: nil, contextPreset: nil,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertFalse(ends)
    XCTAssertFalse(state.isEnabled)
    XCTAssertNil(state.customPreset)
  }

  func testButtonsOfThisOpenLobbyTurnTheSwitchOn() {
    var state = LobbyQuickAddState()
    let ends = state.restore(
      savedPreset: nil, contextLobbyID: lobbyID, contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertFalse(ends)
    XCTAssertTrue(state.isEnabled)
    XCTAssertEqual(state.customPreset, spritz)
  }

  func testTheCustomButtonSavedForThisLobbyWinsOverTheOneOnTheButtons() {
    var state = LobbyQuickAddState()
    _ = state.restore(
      savedPreset: cider, contextLobbyID: lobbyID, contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertEqual(state.customPreset, cider)
  }

  func testButtonsOfAnotherLobbyAreLeftAloneAndTheSwitchIsOff() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    let ends = state.restore(
      savedPreset: cider, contextLobbyID: UUID(), contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertFalse(ends)
    XCTAssertFalse(state.isEnabled)
    // The custom button saved for this lobby is still taken over; the other
    // lobby's is not.
    XCTAssertEqual(state.customPreset, cider)
  }

  func testAnotherLobbysCustomButtonIsNotTakenOver() {
    var state = LobbyQuickAddState()
    _ = state.restore(
      savedPreset: nil, contextLobbyID: UUID(), contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertNil(state.customPreset)
  }

  func testButtonsOfThisLobbyAreEndedWhenItIsClosed() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    let ends = state.restore(
      savedPreset: nil, contextLobbyID: lobbyID, contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: false
    )
    XCTAssertTrue(ends)
    XCTAssertFalse(state.isEnabled)
  }

  func testButtonsOfAnotherLobbyAreNotEndedByAClosedOne() {
    var state = LobbyQuickAddState()
    let ends = state.restore(
      savedPreset: nil, contextLobbyID: UUID(), contextPreset: nil,
      lobbyID: lobbyID, isLobbyActive: false
    )
    XCTAssertFalse(ends)
  }

  func testReadingAgainKeepsTheCustomButtonHeld() {
    var state = LobbyQuickAddState()
    state.setCustomPreset(cider)
    _ = state.restore(
      savedPreset: nil, contextLobbyID: lobbyID, contextPreset: spritz,
      lobbyID: lobbyID, isLobbyActive: true
    )
    XCTAssertEqual(state.customPreset, cider)
  }

  // MARK: the switch

  func testAnOpenLobbyWithLiveActivitiesAllowedIsNotRefused() {
    XCTAssertNil(LobbyQuickAddState.refusal(isLobbyActive: true, activitiesAllowed: true))
  }

  func testAClosedLobbyIsRefused() {
    XCTAssertEqual(
      LobbyQuickAddState.refusal(isLobbyActive: false, activitiesAllowed: true),
      .lobbyClosed
    )
  }

  func testLiveActivitiesSwitchedOffIsRefused() {
    XCTAssertEqual(
      LobbyQuickAddState.refusal(isLobbyActive: true, activitiesAllowed: false),
      .activitiesSwitchedOff
    )
  }

  func testAClosedLobbyIsNamedBeforeTheSettings() {
    XCTAssertEqual(
      LobbyQuickAddState.refusal(isLobbyActive: false, activitiesAllowed: false),
      .lobbyClosed
    )
  }

  func testTheSentencesOfTheRefusals() {
    XCTAssertEqual(
      LobbyQuickAddState.Refusal.lobbyClosed.message,
      "This lobby is closed. Widget quick add is unavailable."
    )
    XCTAssertEqual(
      LobbyQuickAddState.Refusal.activitiesSwitchedOff.message,
      QuickAddWidgetSection.activitiesSwitchedOffMessage
    )
    XCTAssertEqual(
      LobbyQuickAddState.Refusal.notSignedIn.message,
      "Could not activate widget quick add. Please sign in again."
    )
  }

  func testWithoutATokenOrAUserTheSwitchIsRefused() {
    var state = LobbyQuickAddState()
    XCTAssertEqual(state.signInRefusal(userID: userID), .notSignedIn)
    state.setAccessToken("token")
    XCTAssertEqual(state.signInRefusal(userID: nil), .notSignedIn)
    XCTAssertNil(state.signInRefusal(userID: userID))
  }

  func testTurningOffKeepsTheTokenAndTheCustomButton() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    state.setAccessToken("token")
    state.setCustomPreset(spritz)
    state.turnOff()
    XCTAssertFalse(state.isEnabled)
    XCTAssertEqual(state.accessToken, "token")
    XCTAssertEqual(state.customPreset, spritz)
  }

  // MARK: the token

  func testATokenOnceSetNeedsNoAsking() {
    var state = LobbyQuickAddState()
    state.setAccessToken("token")
    XCTAssertFalse(state.needsAccessToken)
  }

  func testANewTokenReplacesTheOldOne() {
    var state = LobbyQuickAddState()
    state.setAccessToken("old")
    XCTAssertTrue(state.replaceAccessToken(with: "new"))
    XCTAssertEqual(state.accessToken, "new")
  }

  func testTheSameTokenAnEmptyOneOrNoneChangesNothing() {
    var state = LobbyQuickAddState()
    state.setAccessToken("old")
    XCTAssertFalse(state.replaceAccessToken(with: "old"))
    XCTAssertFalse(state.replaceAccessToken(with: ""))
    XCTAssertFalse(state.replaceAccessToken(with: nil))
    XCTAssertEqual(state.accessToken, "old")
  }

  // MARK: writing the buttons

  func testTheButtonsAreWrittenWithTheUserAndTheToken() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    state.setAccessToken("token")
    XCTAssertEqual(
      state.credentials(userID: userID, isLobbyActive: true),
      LobbyQuickAddState.Credentials(userID: userID, accessToken: "token")
    )
  }

  func testTheButtonsAreNotWrittenWithTheSwitchOff() {
    var state = LobbyQuickAddState()
    state.setAccessToken("token")
    XCTAssertNil(state.credentials(userID: userID, isLobbyActive: true))
  }

  func testTheButtonsAreNotWrittenForAClosedLobby() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    state.setAccessToken("token")
    XCTAssertNil(state.credentials(userID: userID, isLobbyActive: false))
  }

  func testTheButtonsAreNotWrittenWithoutAUserOrAToken() {
    var state = LobbyQuickAddState()
    state.isEnabled = true
    XCTAssertNil(state.credentials(userID: userID, isLobbyActive: true))
    state.setAccessToken("token")
    XCTAssertNil(state.credentials(userID: nil, isLobbyActive: true))
  }

  func testTheVoteIsOfferedOnlyForAnOpenMotionNotYetVotedOn() {
    let other = UUID()
    XCTAssertFalse(LobbyQuickAddState.showsMotionVote(voterIDs: nil, userID: userID))
    XCTAssertTrue(LobbyQuickAddState.showsMotionVote(voterIDs: [], userID: userID))
    XCTAssertTrue(LobbyQuickAddState.showsMotionVote(voterIDs: [other], userID: userID))
    XCTAssertFalse(LobbyQuickAddState.showsMotionVote(voterIDs: [other, userID], userID: userID))
  }
}
