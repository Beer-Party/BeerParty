import CoreLocation
import XCTest
@testable import BeerParty

@MainActor
final class MemberMapRowsTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func row(
    _ nickname: String = "Ada",
    userID: UUID = UUID(),
    minutesOld: Double = 1,
    lat: Double = 52.52,
    lng: Double = 13.405
  ) -> MemberLocationData {
    MemberLocationData(
      userId: userID,
      nickname: nickname,
      lat: lat,
      lng: lng,
      updatedAt: now.addingTimeInterval(-minutesOld * 60),
      profilePicPath: nil
    )
  }

  private func loaded(_ rows: [MemberLocationData]) -> MemberMapRows {
    var mapRows = MemberMapRows()
    mapRows.loaded(rows)
    return mapRows
  }

  func testStartsEmptyAndNotCentred() {
    let mapRows = MemberMapRows()

    XCTAssertTrue(mapRows.rows.isEmpty)
    XCTAssertTrue(mapRows.visible(now: now).isEmpty)
    XCTAssertTrue(mapRows.coordinates(now: now).isEmpty)
    XCTAssertTrue(mapRows.wantsCentring)
  }

  func testFreshPositionIsVisible() {
    let mapRows = loaded([row("Ada", minutesOld: 1)])

    XCTAssertEqual(mapRows.visible(now: now).map(\.nickname), ["Ada"])
  }

  func testPositionOlderThanFiveMinutesIsHiddenButKept() {
    let mapRows = loaded([row("Ada", minutesOld: 1), row("Bo", minutesOld: 6)])

    XCTAssertEqual(mapRows.visible(now: now).map(\.nickname), ["Ada"])
    XCTAssertEqual(mapRows.rows.map(\.nickname), ["Ada", "Bo"])
  }

  func testPositionOfExactlyFiveMinutesIsStillVisible() {
    let mapRows = loaded([row("Ada", minutesOld: 5)])

    XCTAssertEqual(mapRows.visible(now: now).count, 1)
    XCTAssertTrue(mapRows.visible(now: now.addingTimeInterval(1)).isEmpty)
  }

  func testPositionDatedAheadIsVisible() {
    // A sending phone whose clock is fast; today the map shows it.
    let mapRows = loaded([row("Ada", minutesOld: -3)])

    XCTAssertEqual(mapRows.visible(now: now).count, 1)
  }

  func testVisibleKeepsTheOrderOfTheLoad() {
    let mapRows = loaded([row("Cy"), row("Ada"), row("Bo", minutesOld: 9), row("Di")])

    XCTAssertEqual(mapRows.visible(now: now).map(\.nickname), ["Cy", "Ada", "Di"])
  }

  func testAPinGoesStaleAsTimePasses() {
    let mapRows = loaded([row("Ada", minutesOld: 4)])

    XCTAssertEqual(mapRows.visible(now: now).count, 1)
    XCTAssertTrue(mapRows.visible(now: now.addingTimeInterval(2 * 60)).isEmpty)
  }

  func testNewLoadReplacesTheOldRows() {
    var mapRows = loaded([row("Ada"), row("Bo")])

    mapRows.loaded([row("Cy")])

    XCTAssertEqual(mapRows.rows.map(\.nickname), ["Cy"])
  }

  func testEmptyLoadClearsTheMap() {
    var mapRows = loaded([row("Ada")])

    mapRows.loaded([])

    XCTAssertTrue(mapRows.visible(now: now).isEmpty)
  }

  func testCoordinatesAreThoseOfTheVisiblePinsOnly() {
    let mapRows = loaded([
      row("Ada", lat: 52.5, lng: 13.4),
      row("Bo", minutesOld: 30, lat: 48.1, lng: 11.6),
      row("Cy", lat: 53.6, lng: 10.0)
    ])

    let coordinates = mapRows.coordinates(now: now)

    XCTAssertEqual(coordinates.map(\.latitude), [52.5, 53.6])
    XCTAssertEqual(coordinates.map(\.longitude), [13.4, 10.0])
  }

  func testCentredIsRememberedAcrossLoads() {
    var mapRows = loaded([row("Ada")])
    XCTAssertTrue(mapRows.wantsCentring)

    mapRows.centred()
    mapRows.loaded([row("Ada"), row("Bo")])

    XCTAssertFalse(mapRows.wantsCentring)
    XCTAssertTrue(mapRows.hasCentred)
  }

  func testLoadAloneDoesNotCountAsCentred() {
    // Nobody shared yet: the map waits for the first pin before it moves.
    var mapRows = MemberMapRows()

    mapRows.loaded([])

    XCTAssertTrue(mapRows.wantsCentring)
  }

  func testRemoveTakesOnlyThatMembersPin() {
    let me = UUID()
    var mapRows = loaded([row("Ada"), row("Me", userID: me), row("Bo")])

    mapRows.remove(userID: me)

    XCTAssertEqual(mapRows.rows.map(\.nickname), ["Ada", "Bo"])
  }

  func testRemoveWithoutAUserChangesNothing() {
    var mapRows = loaded([row("Ada"), row("Bo")])

    mapRows.remove(userID: nil)

    XCTAssertEqual(mapRows.rows.count, 2)
  }

  func testRemoveOfSomeoneNotOnTheMapChangesNothing() {
    var mapRows = loaded([row("Ada")])

    mapRows.remove(userID: UUID())

    XCTAssertEqual(mapRows.rows.count, 1)
  }

  func testRemovedPinComesBackWithTheNextLoad() {
    // The view removes the own pin after "Made it home"; if the server still
    // holds the position at the next refresh, the refresh decides.
    let me = UUID()
    var mapRows = loaded([row("Me", userID: me)])
    mapRows.remove(userID: me)

    mapRows.loaded([row("Me", userID: me)])

    XCTAssertEqual(mapRows.rows.count, 1)
  }
}
