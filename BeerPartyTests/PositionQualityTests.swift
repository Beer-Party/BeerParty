import XCTest
@testable import BeerParty

@MainActor
final class PositionQualityTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func mayBeShared(accuracy: Double, secondsOld: TimeInterval = 1) -> Bool {
    PositionQuality.mayBeShared(
      horizontalAccuracy: accuracy,
      timestamp: now.addingTimeInterval(-secondsOld),
      now: now
    )
  }

  func testAFreshExactPositionIsShared() {
    XCTAssertTrue(mayBeShared(accuracy: 5))
    XCTAssertTrue(mayBeShared(accuracy: 0))
    XCTAssertTrue(mayBeShared(accuracy: 65))
  }

  func testAPositionThatIsNotValidIsNotShared() {
    XCTAssertFalse(mayBeShared(accuracy: -1))
  }

  func testAPositionFromTheMobileMastAloneIsNotShared() {
    XCTAssertFalse(mayBeShared(accuracy: 500))
    XCTAssertFalse(mayBeShared(accuracy: 1_414))
    // "Precise Location" switched off gives circles of several kilometres.
    XCTAssertFalse(mayBeShared(accuracy: 5_000))
  }

  func testTheLimitOfUncertaintyItselfIsStillShared() {
    XCTAssertEqual(PositionQuality.maxUncertaintyMeters, 150)
    XCTAssertTrue(mayBeShared(accuracy: 150))
    XCTAssertFalse(mayBeShared(accuracy: 150.5))
  }

  func testAPositionIOSKeptFromEarlierIsNotShared() {
    XCTAssertFalse(mayBeShared(accuracy: 5, secondsOld: 10 * 60))
    XCTAssertFalse(mayBeShared(accuracy: 5, secondsOld: 121))
  }

  func testTheLimitOfAgeItselfIsStillShared() {
    XCTAssertEqual(PositionQuality.maxAge, 120)
    XCTAssertTrue(mayBeShared(accuracy: 5, secondsOld: 120))
    XCTAssertTrue(mayBeShared(accuracy: 5, secondsOld: 30))
  }

  func testATimeSlightlyAheadOfTheClockIsNotOld() {
    XCTAssertTrue(mayBeShared(accuracy: 5, secondsOld: -3))
  }

  func testAnOldAndWidePositionIsNotShared() {
    XCTAssertFalse(mayBeShared(accuracy: 800, secondsOld: 600))
  }
}
