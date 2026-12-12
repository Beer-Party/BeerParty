import XCTest
@testable import BeerParty

@MainActor
final class LobbyActionsTests: XCTestCase {

  private func kinds(_ state: LobbyActions.Situation) -> [LobbyActions.Kind] {
    LobbyActions.items(for: state).map(\.kind)
  }

  private func item(_ kind: LobbyActions.Kind, in state: LobbyActions.Situation) -> LobbyActions.Item? {
    LobbyActions.items(for: state).first { $0.kind == kind }
  }

  func testAGuestCanSayHomeAndLeave() {
    let state = LobbyActions.Situation(isCreator: false)
    XCTAssertEqual(kinds(state), [.madeItHome, .leaveLobby])
    XCTAssertEqual(item(.madeItHome, in: state)?.title, "Made it home")
    XCTAssertEqual(item(.leaveLobby, in: state)?.title, "Leave Lobby")
    XCTAssertEqual(item(.madeItHome, in: state)?.isDisabled, false)
    XCTAssertEqual(item(.leaveLobby, in: state)?.isDisabled, false)
    XCTAssertFalse(LobbyActions.showsMadeItHomeSentLine(for: state))
  }

  func testTheHostOfAnOpenLobbyCanCloseAndDeleteButNotLeave() {
    let state = LobbyActions.Situation(isCreator: true, isLobbyActive: true)
    XCTAssertEqual(kinds(state), [.madeItHome, .closingTime, .deleteLobby])
    XCTAssertEqual(item(.closingTime, in: state)?.title, "Closing Time")
    XCTAssertEqual(item(.deleteLobby, in: state)?.title, "Delete Lobby")
  }

  func testAClosedLobbyHasNoClosingTime() {
    let state = LobbyActions.Situation(isCreator: true, isLobbyActive: false)
    XCTAssertEqual(kinds(state), [.madeItHome, .deleteLobby])
  }

  func testAGuestCanLeaveAClosedLobby() {
    let state = LobbyActions.Situation(isCreator: false, isLobbyActive: false)
    XCTAssertEqual(kinds(state), [.madeItHome, .leaveLobby])
  }

  func testAfterMadeItHomeTheLineReplacesTheButton() {
    let state = LobbyActions.Situation(isCreator: false, hasSentMadeItHome: true)
    XCTAssertTrue(LobbyActions.showsMadeItHomeSentLine(for: state))
    XCTAssertEqual(kinds(state), [.leaveLobby])
  }

  func testMadeItHomeWhileSending() {
    let state = LobbyActions.Situation(isSendingMadeItHome: true)
    XCTAssertEqual(item(.madeItHome, in: state)?.title, "Sending...")
    XCTAssertEqual(item(.madeItHome, in: state)?.isDisabled, true)
  }

  func testMadeItHomeIsOffWhenItCanNoLongerBeSent() {
    let state = LobbyActions.Situation(isLobbyActive: false, canSendMadeItHome: false)
    XCTAssertEqual(item(.madeItHome, in: state)?.title, "Made it home")
    XCTAssertEqual(item(.madeItHome, in: state)?.isDisabled, true)
  }

  func testMadeItHomeIsOffWhileTheUserIsNotInTheMemberList() {
    let state = LobbyActions.Situation(hasNickname: false)
    XCTAssertEqual(item(.madeItHome, in: state)?.isDisabled, true)
  }

  func testTheFirstTapChangesTheWords() {
    let host = LobbyActions.Situation(isCreator: true, isCloseArmed: true, isDeleteArmed: true)
    XCTAssertEqual(item(.closingTime, in: host)?.title, "Confirm Closing Time")
    XCTAssertEqual(item(.deleteLobby, in: host)?.title, "Confirm Delete Lobby")

    let guest = LobbyActions.Situation(isCreator: false, isLeaveArmed: true)
    XCTAssertEqual(item(.leaveLobby, in: guest)?.title, "Confirm Leave Lobby")
  }

  func testWhileClosingDeletingOrLeavingTheButtonsAreOff() {
    let host = LobbyActions.Situation(isCreator: true, isLifecycleActionLoading: true)
    XCTAssertEqual(item(.closingTime, in: host)?.isDisabled, true)
    XCTAssertEqual(item(.deleteLobby, in: host)?.isDisabled, true)
    // "Made it home" is its own action and stays usable.
    XCTAssertEqual(item(.madeItHome, in: host)?.isDisabled, false)

    let guest = LobbyActions.Situation(isCreator: false, isLifecycleActionLoading: true)
    XCTAssertEqual(item(.leaveLobby, in: guest)?.isDisabled, true)
  }

  func testOnlyMadeItHomeIsTheMainButton() {
    XCTAssertEqual(LobbyActions.emphasis(for: .madeItHome), .main)
    for kind in [LobbyActions.Kind.closingTime, .deleteLobby, .leaveLobby] {
      XCTAssertNotEqual(LobbyActions.emphasis(for: kind), .main)
    }
  }

  func testOnlyDeletingIsMarkedAsAWarning() {
    XCTAssertEqual(LobbyActions.emphasis(for: .deleteLobby), .warning)
    XCTAssertEqual(LobbyActions.emphasis(for: .closingTime), .quiet)
    XCTAssertEqual(LobbyActions.emphasis(for: .leaveLobby), .quiet)
  }

  func testEveryButtonAppearsAtMostOnce() {
    let states = [
      LobbyActions.Situation(isCreator: true),
      LobbyActions.Situation(isCreator: false),
      LobbyActions.Situation(isCreator: true, isLobbyActive: false, hasSentMadeItHome: true)
    ]
    for state in states {
      let found = kinds(state)
      XCTAssertEqual(Set(found).count, found.count)
    }
  }
}
