import XCTest
@testable import BeerParty

@MainActor
final class LobbyDrinkListTests: XCTestCase {
  private let start = Date(timeIntervalSince1970: 1_800_000_000)
  private let anna = UUID()
  private let ben = UUID()

  private func minute(_ value: Double) -> Date {
    start.addingTimeInterval(value * 60)
  }

  private func drink(
    id: UUID = UUID(),
    by userId: UUID,
    _ name: String = "Beer",
    abv: Double = 5,
    minute value: Double
  ) -> LobbyDrink {
    LobbyDrink(id: id, userId: userId, name: name, volumeMl: 330, abv: abv, consumedAt: minute(value))
  }

  // "Made it home" as an older app version writes it: a row among the drinks.
  private func homeRow(by userId: UUID, minute value: Double) -> LobbyDrink {
    LobbyDrink(
      id: UUID(),
      userId: userId,
      name: "\(LobbyBackendService.madeItHomeDrinkPrefix)Anna",
      volumeMl: 0,
      abv: 0,
      consumedAt: minute(value)
    )
  }

  func testBeforeTheLoadThereIsNothingAndNoCursor() {
    let list = LobbyDrinkList()
    XCTAssertEqual(list.shown, [])
    XCTAssertNil(list.cursor)
    XCTAssertFalse(list.isAdding)
  }

  func testTheLoadShowsTheDrinksAndLeavesThePrefixedRowsOut() {
    let beer = drink(by: anna, minute: 0)
    let wine = drink(by: ben, "Wine", abv: 12, minute: 5)
    var list = LobbyDrinkList()

    list.loaded(rows: [beer, wine, homeRow(by: anna, minute: 9)], now: minute(30))

    XCTAssertEqual(list.shown, [beer, wine])
  }

  // The prefixed row is the newest row: asking from an earlier time would
  // bring it, and its announcement, again.
  func testTheCursorIsTheNewestRowPrefixedRowsIncluded() {
    var list = LobbyDrinkList()
    list.loaded(rows: [drink(by: anna, minute: 0), homeRow(by: anna, minute: 9)], now: minute(30))
    XCTAssertEqual(list.cursor, minute(9))
  }

  func testAnEmptyLobbyAsksFromNowOn() {
    var list = LobbyDrinkList()
    list.loaded(rows: [], now: minute(30))
    XCTAssertEqual(list.shown, [])
    XCTAssertEqual(list.cursor, minute(30))
  }

  func testALoadReplacesWhatWasShown() {
    var list = LobbyDrinkList()
    list.loaded(rows: [drink(by: anna, minute: 0)], now: minute(1))
    let later = drink(by: ben, minute: 20)

    list.loaded(rows: [later], now: minute(21))

    XCTAssertEqual(list.shown, [later])
    XCTAssertEqual(list.cursor, minute(20))
  }

  func testAddingIsOnUntilItIsFinished() {
    var list = LobbyDrinkList()
    list.beginAdding()
    XCTAssertTrue(list.isAdding)
    list.finishAdding()
    XCTAssertFalse(list.isAdding)
  }

  // "When: 30 minutes ago": the new drink belongs before the one shown.
  func testAnAddedDrinkIsPutInOrderOfTime() {
    let shown = drink(by: ben, minute: 10)
    let earlier = drink(by: anna, minute: 5)
    var list = LobbyDrinkList()
    list.loaded(rows: [shown], now: minute(11))

    list.added(earlier)

    XCTAssertEqual(list.shown, [earlier, shown])
  }

  // B33: a row another phone wrote before the new drink must still be
  // asked for.
  func testAnAddedDrinkDoesNotMoveTheCursor() {
    var list = LobbyDrinkList()
    list.loaded(rows: [drink(by: ben, minute: 10)], now: minute(11))

    list.added(drink(by: anna, minute: 15))

    XCTAssertEqual(list.cursor, minute(10))
  }

  func testAnUpdatedDrinkTakesThePlaceOfTheOldOne() {
    let id = UUID()
    let other = drink(by: ben, minute: 3)
    var list = LobbyDrinkList()
    list.loaded(rows: [drink(id: id, by: anna, "Beer", abv: 5, minute: 0), other], now: minute(5))

    let corrected = drink(id: id, by: anna, "Wine", abv: 12, minute: 0)
    list.updated(corrected)

    XCTAssertEqual(list.shown, [corrected, other])
  }

  // The full reload took the drink away while the sheet was open.
  func testAnUpdateOfADrinkThatIsGoneDoesNotPutItBack() {
    let other = drink(by: ben, minute: 3)
    var list = LobbyDrinkList()
    list.loaded(rows: [other], now: minute(5))

    list.updated(drink(by: anna, minute: 0))

    XCTAssertEqual(list.shown, [other])
  }

  func testARemovedDrinkIsGone() {
    let beer = drink(by: anna, minute: 0)
    let wine = drink(by: ben, minute: 5)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer, wine], now: minute(6))

    list.removed(id: beer.id)

    XCTAssertEqual(list.shown, [wine])
    XCTAssertEqual(list.cursor, minute(5))
  }

  func testTheRefreshAddsNewDrinksAndMovesTheCursor() {
    let beer = drink(by: anna, minute: 0)
    let wine = drink(by: ben, minute: 7)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer], now: minute(1))

    list.refreshed(with: [wine])

    XCTAssertEqual(list.shown, [beer, wine])
    XCTAssertEqual(list.cursor, minute(7))
  }

  func testARefreshWithoutRowsChangesNothing() {
    let beer = drink(by: anna, minute: 0)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer], now: minute(1))

    list.refreshed(with: [])

    XCTAssertEqual(list.shown, [beer])
    XCTAssertEqual(list.cursor, minute(0))
  }

  // The own drink comes again with the next refresh (the cursor stayed
  // behind it), and the full reload may have brought a drink first.
  func testTheRefreshDoesNotAddADrinkTwice() {
    let beer = drink(by: anna, minute: 0)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer], now: minute(1))
    let own = drink(by: anna, minute: 4)
    list.added(own)

    list.refreshed(with: [own])

    XCTAssertEqual(list.shown, [beer, own])
    XCTAssertEqual(list.cursor, minute(4))
  }

  func testAPrefixedRowInTheRefreshMovesTheCursorOnly() {
    let beer = drink(by: anna, minute: 0)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer], now: minute(1))

    list.refreshed(with: [homeRow(by: ben, minute: 12)])

    XCTAssertEqual(list.shown, [beer])
    XCTAssertEqual(list.cursor, minute(12))
  }

  // Another member corrected a drink: only the full reload sees that.
  func testTheReloadBringsAnotherMembersCorrection() {
    let id = UUID()
    let before = drink(id: id, by: ben, "Beer", abv: 5, minute: 0)
    let after = drink(id: id, by: ben, "Beer", abv: 0.5, minute: 0)
    var list = LobbyDrinkList()
    list.loaded(rows: [before], now: minute(1))

    list.reloaded(shownBefore: list.shown, fetched: [after, homeRow(by: ben, minute: 2)])

    XCTAssertEqual(list.shown, [after])
    XCTAssertEqual(list.cursor, minute(0))
  }

  // A drink was added on this phone while the reload was on its way: the
  // answer may be older than that, so it is dropped.
  func testAReloadThatTheListHasMovedOnFromIsDropped() {
    let beer = drink(by: anna, minute: 0)
    var list = LobbyDrinkList()
    list.loaded(rows: [beer], now: minute(1))
    let shownBefore = list.shown
    let own = drink(by: anna, minute: 3)
    list.added(own)

    list.reloaded(shownBefore: shownBefore, fetched: [beer])

    XCTAssertEqual(list.shown, [beer, own])
  }
}
