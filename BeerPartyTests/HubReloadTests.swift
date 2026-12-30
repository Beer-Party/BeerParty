import XCTest
@testable import BeerParty

@MainActor
final class HubReloadTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  // Cannot happen on the hub (it loads when it appears), but "never" must
  // not mean "fresh".
  func testAHubThatNeverLoadedIsDue() {
    XCTAssertTrue(HubReload.isDue(lastLoadedAt: nil, now: now))
  }

  // A look at a message and back.
  func testAFreshLoadIsNotRepeated() {
    XCTAssertFalse(HubReload.isDue(lastLoadedAt: now, now: now))
    XCTAssertFalse(HubReload.isDue(lastLoadedAt: now.addingTimeInterval(-10), now: now))
    XCTAssertFalse(HubReload.isDue(lastLoadedAt: now.addingTimeInterval(-59), now: now))
  }

  func testFromOneMinuteOnTheHubIsReadAgain() {
    XCTAssertTrue(
      HubReload.isDue(lastLoadedAt: now.addingTimeInterval(-HubReload.minimumAge), now: now)
    )
    XCTAssertTrue(HubReload.isDue(lastLoadedAt: now.addingTimeInterval(-300), now: now))
  }

  // The case of U27: left on the hub in the evening, opened the next day.
  func testTheNextDayIsDue() {
    XCTAssertTrue(HubReload.isDue(lastLoadedAt: now.addingTimeInterval(-14 * 3600), now: now))
  }

  // The clock was set back after the last load.
  func testALoadInTheFutureIsDue() {
    XCTAssertTrue(HubReload.isDue(lastLoadedAt: now.addingTimeInterval(120), now: now))
  }
}
