import XCTest
@testable import BeerParty

@MainActor
final class BACUploadTests: XCTestCase {

  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func uploaded(_ bac: Double, secondsAgo: TimeInterval) -> BACUpload {
    var upload = BACUpload()
    upload.sent(bac, at: now.addingTimeInterval(-secondsAgo))
    return upload
  }

  // MARK: - Before the first write

  func testNothingIsKnownAtFirst() {
    let upload = BACUpload()
    XCTAssertNil(upload.lastAt)
    XCTAssertNil(upload.lastValue)
  }

  func testFirstTimedWriteIsDue() {
    let upload = BACUpload()
    XCTAssertTrue(upload.mayBeDue(at: now, forced: false))
    XCTAssertTrue(upload.isWorthSending(0, forced: false))
  }

  // MARK: - The time between two timed writes

  func testTimedWriteWaitsFourMinutes() {
    let upload = uploaded(0.4, secondsAgo: 239)
    XCTAssertFalse(upload.mayBeDue(at: now, forced: false))
  }

  func testTimedWriteIsDueAfterFourMinutes() {
    let upload = uploaded(0.4, secondsAgo: 240)
    XCTAssertTrue(upload.mayBeDue(at: now, forced: false))
  }

  func testFiveMinuteTimerIsNeverHeldBack() {
    // The timer fires every 300 seconds; the wait must stay below that.
    XCTAssertLessThan(BACUpload.minimumInterval, 300)
    let upload = uploaded(0.4, secondsAgo: 300)
    XCTAssertTrue(upload.mayBeDue(at: now, forced: false))
  }

  func testForcedWriteDoesNotWait() {
    let upload = uploaded(0.4, secondsAgo: 1)
    XCTAssertTrue(upload.mayBeDue(at: now, forced: true))
  }

  func testTimedWriteWaitsWhenTheLastOneCarriesALaterTime() {
    // After a drink timed a little ahead, the write carries that time.
    let upload = uploaded(0.4, secondsAgo: -60)
    XCTAssertFalse(upload.mayBeDue(at: now, forced: false))
    XCTAssertTrue(upload.mayBeDue(at: now, forced: true))
  }

  // MARK: - The value

  func testUnchangedValueIsNotSentAgain() {
    let upload = uploaded(0.4, secondsAgo: 600)
    XCTAssertFalse(upload.isWorthSending(0.4, forced: false))
  }

  func testSmallChangeIsNotSent() {
    let upload = uploaded(0.4, secondsAgo: 600)
    XCTAssertFalse(upload.isWorthSending(0.404, forced: false))
    XCTAssertFalse(upload.isWorthSending(0.396, forced: false))
  }

  func testChangeUpOrDownIsSent() {
    let upload = uploaded(0.4, secondsAgo: 600)
    XCTAssertTrue(upload.isWorthSending(0.41, forced: false))
    XCTAssertTrue(upload.isWorthSending(0.39, forced: false))
  }

  func testSoberingUpToZeroIsSent() {
    let upload = uploaded(0.02, secondsAgo: 600)
    XCTAssertTrue(upload.isWorthSending(0, forced: false))
  }

  func testForcedWriteSendsAnUnchangedValue() {
    let upload = uploaded(0.4, secondsAgo: 600)
    XCTAssertTrue(upload.isWorthSending(0.4, forced: true))
  }

  // MARK: - After a write

  func testSentKeepsTimeAndValue() {
    var upload = BACUpload()
    upload.sent(0.31, at: now)
    XCTAssertEqual(upload.lastAt, now)
    XCTAssertEqual(upload.lastValue, 0.31)
  }

  func testLaterWriteReplacesTheEarlierOne() {
    var upload = uploaded(0.4, secondsAgo: 600)
    upload.sent(0.55, at: now)
    XCTAssertEqual(upload.lastAt, now)
    XCTAssertEqual(upload.lastValue, 0.55)
    XCTAssertFalse(upload.mayBeDue(at: now.addingTimeInterval(120), forced: false))
    XCTAssertFalse(upload.isWorthSending(0.552, forced: false))
  }

  func testFailedWriteLeavesTheNextTimedOneDue() {
    // The screen reports only a write that worked.
    let upload = uploaded(0.4, secondsAgo: 300)
    XCTAssertTrue(upload.mayBeDue(at: now, forced: false))
    XCTAssertTrue(upload.isWorthSending(0.45, forced: false))
  }
}
