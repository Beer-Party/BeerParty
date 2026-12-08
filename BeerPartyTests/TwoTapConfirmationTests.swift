import XCTest
@testable import BeerParty

@MainActor
final class TwoTapConfirmationTests: XCTestCase {

  private func armingNumber(_ tap: TwoTapConfirmation.Tap) -> Int? {
    if case .armed(_, let arming) = tap { return arming }
    return nil
  }

  func testNothingIsArmedAtFirst() {
    let confirmation = TwoTapConfirmation()
    XCTAssertFalse(confirmation.isArmed(.closingTime))
    XCTAssertFalse(confirmation.isArmed(.deleteLobby))
    XCTAssertFalse(confirmation.isArmed(.leaveLobby))
  }

  func testTheFirstTapArmsAndTheSecondConfirms() {
    var confirmation = TwoTapConfirmation()

    let first = confirmation.tap(.deleteLobby)
    XCTAssertEqual(
      first,
      .armed(prompt: "Tap 'Confirm Delete Lobby' within 8 seconds to delete permanently.", arming: 1)
    )
    XCTAssertTrue(confirmation.isArmed(.deleteLobby))

    XCTAssertEqual(confirmation.tap(.deleteLobby), .confirmed)
    XCTAssertFalse(confirmation.isArmed(.deleteLobby))
  }

  func testEachActionHasItsOwnPrompt() {
    XCTAssertEqual(
      TwoTapConfirmation.prompt(for: .closingTime),
      "Tap 'Confirm Closing Time' within 8 seconds to close the lobby."
    )
    XCTAssertEqual(
      TwoTapConfirmation.prompt(for: .leaveLobby),
      "Leaving removes the drinks you logged in this lobby. Tap 'Confirm Leave Lobby' within 8 seconds to leave."
    )
    XCTAssertEqual(TwoTapConfirmation.window, 8)
  }

  func testMadeItHomeNeedsNoSecondTap() {
    var confirmation = TwoTapConfirmation()
    XCTAssertFalse(TwoTapConfirmation.needsSecondTap(.madeItHome))
    XCTAssertTrue(TwoTapConfirmation.needsSecondTap(.closingTime))
    XCTAssertEqual(confirmation.tap(.madeItHome), .confirmed)
    XCTAssertFalse(confirmation.isArmed(.madeItHome))
  }

  func testAfterEightSecondsTheButtonIsAsItWas() throws {
    var confirmation = TwoTapConfirmation()
    let arming = try XCTUnwrap(armingNumber(confirmation.tap(.leaveLobby)))

    confirmation.expire(arming: arming)

    XCTAssertFalse(confirmation.isArmed(.leaveLobby))
    // The next tap is a first tap again.
    XCTAssertNotEqual(confirmation.tap(.leaveLobby), .confirmed)
  }

  func testAnEarlierTapsEightSecondsDoNotSwitchALaterOneOff() throws {
    var confirmation = TwoTapConfirmation()
    let early = try XCTUnwrap(armingNumber(confirmation.tap(.closingTime)))
    confirmation.expire(arming: early)
    let late = try XCTUnwrap(armingNumber(confirmation.tap(.closingTime)))
    XCTAssertNotEqual(early, late)

    // The first timer reports a second time, or late.
    confirmation.expire(arming: early)

    XCTAssertTrue(confirmation.isArmed(.closingTime))
    XCTAssertEqual(confirmation.tap(.closingTime), .confirmed)
  }

  func testAFirstTapOnAnotherButtonTakesTheArmedOnesPlace() {
    var confirmation = TwoTapConfirmation()
    _ = confirmation.tap(.closingTime)

    let other = confirmation.tap(.deleteLobby)

    XCTAssertNotEqual(other, .confirmed)
    XCTAssertFalse(confirmation.isArmed(.closingTime))
    XCTAssertTrue(confirmation.isArmed(.deleteLobby))
  }

  func testExpiringAfterTheConfirmingTapChangesNothing() throws {
    var confirmation = TwoTapConfirmation()
    let arming = try XCTUnwrap(armingNumber(confirmation.tap(.deleteLobby)))
    XCTAssertEqual(confirmation.tap(.deleteLobby), .confirmed)

    confirmation.expire(arming: arming)

    XCTAssertFalse(confirmation.isArmed(.deleteLobby))
  }

  func testDisarmingOneButtonLeavesAnotherArmed() {
    var confirmation = TwoTapConfirmation()
    _ = confirmation.tap(.deleteLobby)

    confirmation.disarm(.closingTime)
    XCTAssertTrue(confirmation.isArmed(.deleteLobby))

    confirmation.disarm(.deleteLobby)
    XCTAssertFalse(confirmation.isArmed(.deleteLobby))
  }

  func testResetDisarms() {
    var confirmation = TwoTapConfirmation()
    _ = confirmation.tap(.leaveLobby)
    confirmation.reset()
    XCTAssertFalse(confirmation.isArmed(.leaveLobby))
  }
}
