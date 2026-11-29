import XCTest
@testable import BeerParty

@MainActor
final class DrinkTimeTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func minutesBeforeNow(_ minutes: Double) -> Date {
    now.addingTimeInterval(-minutes * 60)
  }

  // MARK: the form's choice

  func testTheChoicesStartWithNowAndEndAtOneHour() {
    XCTAssertEqual(DrinkTime.minutesAgoChoices.first, 0)
    XCTAssertEqual(DrinkTime.minutesAgoChoices.last, DrinkTime.maxMinutesAgo)
    XCTAssertEqual(DrinkTime.minutesAgoChoices, DrinkTime.minutesAgoChoices.sorted())
  }

  func testEveryChoiceHasItsOwnLabel() {
    let labels = DrinkTime.minutesAgoChoices.map(DrinkTime.label(minutesAgo:))
    XCTAssertEqual(labels, ["Now", "15 min ago", "30 min ago", "45 min ago", "1 hour ago"])
  }

  // "Now" leaves the time to the moment of saving, as before this choice existed.
  func testNowAsksForNoTime() {
    XCTAssertNil(DrinkTime.consumedAt(minutesAgo: 0, now: now))
    XCTAssertNil(DrinkTime.consumedAt(minutesAgo: -5, now: now))
  }

  func testAChoiceInThePastGivesThatTime() {
    XCTAssertEqual(DrinkTime.consumedAt(minutesAgo: 30, now: now), minutesBeforeNow(30))
    XCTAssertEqual(DrinkTime.consumedAt(minutesAgo: 60, now: now), minutesBeforeNow(60))
  }

  func testAChoiceCannotGoFurtherBackThanOneHour() {
    XCTAssertEqual(DrinkTime.consumedAt(minutesAgo: 600, now: now), minutesBeforeNow(60))
  }

  // MARK: the time that is saved

  func testWithoutARequestTheDrinkIsSavedAsNow() {
    XCTAssertEqual(DrinkTime.resolved(requested: nil, now: now, lobbyCreatedAt: nil), now)
    XCTAssertEqual(DrinkTime.resolved(requested: nil, now: now, lobbyCreatedAt: minutesBeforeNow(5)), now)
  }

  func testARequestedTimeInThePastIsKept() {
    XCTAssertEqual(
      DrinkTime.resolved(requested: minutesBeforeNow(30), now: now, lobbyCreatedAt: minutesBeforeNow(120)),
      minutesBeforeNow(30)
    )
    XCTAssertEqual(
      DrinkTime.resolved(requested: minutesBeforeNow(30), now: now, lobbyCreatedAt: nil),
      minutesBeforeNow(30)
    )
  }

  func testNeverInTheFuture() {
    XCTAssertEqual(
      DrinkTime.resolved(requested: now.addingTimeInterval(600), now: now, lobbyCreatedAt: nil),
      now
    )
  }

  func testNeverMoreThanAnHourBack() {
    XCTAssertEqual(
      DrinkTime.resolved(requested: minutesBeforeNow(300), now: now, lobbyCreatedAt: nil),
      minutesBeforeNow(60)
    )
  }

  // A lobby made ten minutes ago cannot hold a drink from half an hour ago:
  // the graph starts at the lobby's first drink.
  func testNeverBeforeTheLobbyWasMade() {
    XCTAssertEqual(
      DrinkTime.resolved(requested: minutesBeforeNow(30), now: now, lobbyCreatedAt: minutesBeforeNow(10)),
      minutesBeforeNow(10)
    )
  }

  // The lobby's time is the server's clock. If that is ahead of this phone's,
  // the drink must still not land in the future.
  func testAServerClockAheadOfThePhoneDoesNotPushTheDrinkIntoTheFuture() {
    XCTAssertEqual(
      DrinkTime.resolved(requested: minutesBeforeNow(30), now: now, lobbyCreatedAt: now.addingTimeInterval(90)),
      now
    )
  }

  // MARK: the 15-minute edit window

  func testOnlyARecentDrinkCanBeCorrectedAfterAdding() {
    XCTAssertTrue(DrinkTime.canBeCorrectedAfterAdding(minutesAgo: 0))
    XCTAssertFalse(DrinkTime.canBeCorrectedAfterAdding(minutesAgo: 15))
    XCTAssertFalse(DrinkTime.canBeCorrectedAfterAdding(minutesAgo: 30))
    XCTAssertFalse(DrinkTime.canBeCorrectedAfterAdding(minutesAgo: 60))
  }

  // The note in the form and the rule of the drink history must agree.
  func testTheNoteMatchesWhatTheDrinkHistoryAllows() {
    let userID = UUID()
    for minutes in DrinkTime.minutesAgoChoices where minutes > 0 {
      let drink = LobbyDrink(
        id: UUID(),
        userId: userID,
        name: "Beer",
        volumeMl: 330,
        abv: 5,
        consumedAt: minutesBeforeNow(Double(minutes))
      )
      // One second later, which is the earliest the user could try.
      let canModify = DrinkHistory.canModify(
        drink,
        currentUserID: userID,
        isLobbyActive: true,
        now: now.addingTimeInterval(1)
      )
      XCTAssertEqual(canModify, DrinkTime.canBeCorrectedAfterAdding(minutesAgo: minutes), "\(minutes) minutes ago")
    }
  }
}
