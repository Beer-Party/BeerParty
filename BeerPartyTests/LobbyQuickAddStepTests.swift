import XCTest
@testable import BeerParty

@MainActor
final class LobbyQuickAddStepTests: XCTestCase {

  func testAnOpenLobbyGetsTheDrink() {
    XCTAssertEqual(LobbyQuickAddStep.step(for: .open), .addDrink)
  }

  // Offline, or a sign-in that ran out: the request for the drink itself
  // then says what is wrong.
  func testWithoutAnAnswerTheDrinkIsStillSent() {
    XCTAssertEqual(LobbyQuickAddStep.step(for: .unknown), .addDrink)
  }

  func testAClosedLobbyEndsQuickAddAndSaysSo() {
    XCTAssertEqual(
      LobbyQuickAddStep.step(for: .closed),
      .end(message: "This lobby is closed. Drinks can no longer be added.")
    )
  }

  func testADeletedLobbyEndsQuickAddAndSaysSo() {
    XCTAssertEqual(
      LobbyQuickAddStep.step(for: .gone),
      .end(message: LobbyOpenState.goneMessage)
    )
  }

  // The two endings differ only in their sentence: both take the saved
  // sign-in away (B37; before, a closed lobby kept it).
  func testClosedAndDeletedBothEnd() {
    for state in [LobbyOpenState.closed, .gone] {
      guard case .end = LobbyQuickAddStep.step(for: state) else {
        return XCTFail("\(state) should end quick add")
      }
    }
  }
}
