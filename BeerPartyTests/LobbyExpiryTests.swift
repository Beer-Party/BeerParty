import XCTest
@testable import BeerParty

@MainActor
final class LobbyExpiryTests: XCTestCase {

  private let createdAt = Date(timeIntervalSince1970: 1_800_000_000)

  private func hours(_ value: Double) -> Date {
    createdAt.addingTimeInterval(value * 3600)
  }

  // MARK: has it run out

  func testALobbyRunsOutExactly24HoursAfterItWasMade() {
    XCTAssertFalse(LobbyExpiry.hasRunOut(createdAt: createdAt, now: hours(0)))
    XCTAssertFalse(LobbyExpiry.hasRunOut(createdAt: createdAt, now: hours(23.99)))
    XCTAssertTrue(LobbyExpiry.hasRunOut(createdAt: createdAt, now: hours(24)))
    XCTAssertTrue(LobbyExpiry.hasRunOut(createdAt: createdAt, now: hours(24 * 7)))
  }

  func testALobbyWithNoKnownCreationTimeNeverRunsOut() {
    XCTAssertFalse(LobbyExpiry.hasRunOut(createdAt: nil, now: hours(1000)))
    XCTAssertNil(LobbyExpiry.runsOutAt(createdAt: nil))
  }

  // A phone whose clock is behind the server's does not close a new lobby.
  func testACreationTimeInTheFutureHasNotRunOut() {
    XCTAssertFalse(LobbyExpiry.hasRunOut(createdAt: createdAt, now: hours(-2)))
  }

  // MARK: is it open

  // The bug: on a guest's phone the database still says "open" after 24
  // hours, and the hub showed the lobby as ACTIVE.
  func testADatabaseThatStillSaysOpenDoesNotKeepARunOutLobbyOpen() {
    XCTAssertTrue(LobbyExpiry.isOpen(isActiveInDatabase: true, createdAt: createdAt, now: hours(5)))
    XCTAssertFalse(LobbyExpiry.isOpen(isActiveInDatabase: true, createdAt: createdAt, now: hours(25)))
  }

  func testALobbyTheHostClosedIsClosedAtOnce() {
    XCTAssertFalse(LobbyExpiry.isOpen(isActiveInDatabase: false, createdAt: createdAt, now: hours(1)))
  }

  func testWithoutACreationTimeTheDatabaseDecides() {
    XCTAssertTrue(LobbyExpiry.isOpen(isActiveInDatabase: true, createdAt: nil, now: hours(100)))
    XCTAssertFalse(LobbyExpiry.isOpen(isActiveInDatabase: false, createdAt: nil, now: hours(100)))
  }

  // MARK: when did it close

  func testTheClosingNoteAlwaysWins() {
    let note = hours(3)
    XCTAssertEqual(
      LobbyExpiry.closedAt(note: note, isOpen: false, createdAt: createdAt, now: hours(30)),
      note
    )
    XCTAssertEqual(
      LobbyExpiry.closedAt(note: note, isOpen: false, createdAt: nil, now: hours(30)),
      note
    )
  }

  // The bug: without a note no phone knew a closing time, so "Made it home"
  // and the live updates of the five hours after closing never started.
  func testARunOutLobbyWithoutANoteClosedWhenItRanOut() {
    XCTAssertEqual(
      LobbyExpiry.closedAt(note: nil, isOpen: false, createdAt: createdAt, now: hours(25)),
      hours(24)
    )
  }

  func testAnOpenLobbyHasNoClosingTime() {
    XCTAssertNil(LobbyExpiry.closedAt(note: nil, isOpen: true, createdAt: createdAt, now: hours(5)))
  }

  // Closed by the host before the 24 hours, and the note could not be read:
  // nothing is known, so it counts as closed for good, as before.
  func testAClosedLobbyThatHasNotRunOutAndHasNoNoteHasNoClosingTime() {
    XCTAssertNil(LobbyExpiry.closedAt(note: nil, isOpen: false, createdAt: createdAt, now: hours(5)))
    XCTAssertNil(LobbyExpiry.closedAt(note: nil, isOpen: false, createdAt: nil, now: hours(50)))
  }

  // MARK: together with the five hours after closing

  func testMadeItHomeIsPossibleForFiveHoursAfterALobbyRanOut() {
    func canSend(atHour hour: Double) -> Bool {
      let now = hours(hour)
      let isOpen = LobbyExpiry.isOpen(isActiveInDatabase: true, createdAt: createdAt, now: now)
      let closedAt = LobbyExpiry.closedAt(note: nil, isOpen: isOpen, createdAt: createdAt, now: now)
      return MadeItHomeWindow.canSend(isLobbyActive: isOpen, closedAt: closedAt, now: now)
    }
    XCTAssertTrue(canSend(atHour: 23))
    XCTAssertTrue(canSend(atHour: 24.5))
    XCTAssertTrue(canSend(atHour: 28.9))
    XCTAssertFalse(canSend(atHour: 29))
    XCTAssertFalse(canSend(atHour: 48))
  }
}
