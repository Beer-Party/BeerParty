import XCTest
@testable import BeerParty

@MainActor
final class DatabaseTimestampTests: XCTestCase {

  /// 2026-11-28 20:15:30 UTC.
  private let moment = Date(timeIntervalSince1970: 1_795_896_930)

  func testReadsATimeWithoutFractions() {
    XCTAssertEqual(DatabaseTimestamp.date(from: "2026-11-28T20:15:30+00:00"), moment)
  }

  func testReadsZAsUTC() {
    XCTAssertEqual(DatabaseTimestamp.date(from: "2026-11-28T20:15:30Z"), moment)
  }

  func testReadsThreeDigitsOfFractions() throws {
    let date = try XCTUnwrap(DatabaseTimestamp.date(from: "2026-11-28T20:15:30.250Z"))
    XCTAssertEqual(date.timeIntervalSince(moment), 0.25, accuracy: 0.001)
  }

  // What Postgres sends for a `timestamptz` column.
  func testReadsSixDigitsOfFractions() throws {
    let date = try XCTUnwrap(DatabaseTimestamp.date(from: "2026-11-28T20:15:30.123456+00:00"))
    XCTAssertEqual(date.timeIntervalSince(moment), 0.123, accuracy: 0.001)
  }

  func testAnotherTimeZoneIsTheSameMoment() {
    XCTAssertEqual(DatabaseTimestamp.date(from: "2026-11-28T21:15:30+01:00"), moment)
  }

  func testWithAndWithoutFractionsAgree() {
    XCTAssertEqual(
      DatabaseTimestamp.date(from: "2026-11-28T20:15:30.000+00:00"),
      DatabaseTimestamp.date(from: "2026-11-28T20:15:30+00:00")
    )
  }

  func testRubbishIsNil() {
    XCTAssertNil(DatabaseTimestamp.date(from: ""))
    XCTAssertNil(DatabaseTimestamp.date(from: "yesterday"))
    XCTAssertNil(DatabaseTimestamp.date(from: "2026-11-28"))
    XCTAssertNil(DatabaseTimestamp.date(from: "20:15:30"))
  }

  // The app writes times with `LobbyEventFeed.timestampText`; they have to
  // come back as the same moment.
  func testReadsBackWhatTheAppWrites() throws {
    let text = LobbyEventFeed.timestampText(moment.addingTimeInterval(0.5))
    let date = try XCTUnwrap(DatabaseTimestamp.date(from: text))
    XCTAssertEqual(date.timeIntervalSince(moment), 0.5, accuracy: 0.001)
  }
}
