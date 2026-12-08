import XCTest
@testable import BeerParty

@MainActor
final class BACTimeframeTests: XCTestCase {

  func testTheControlOffersTwoHoursFiveHoursAndAllInThatOrder() {
    XCTAssertEqual(BACTimeframe.allCases.map(\.label), ["2h", "5h", "All"])
  }

  func testEachTimeframeHasItsLength() {
    XCTAssertEqual(BACTimeframe.past2Hours.duration, 7_200)
    XCTAssertEqual(BACTimeframe.past5Hours.duration, 18_000)
    XCTAssertNil(BACTimeframe.all.duration)
  }

  func testVoiceOverHearsWordsNotLetters() {
    XCTAssertEqual(
      BACTimeframe.allCases.map(\.spokenLabel),
      ["Last 2 hours", "Last 5 hours", "Everything"]
    )
  }

  func testEveryOptionCanBeToldApart() {
    XCTAssertEqual(Set(BACTimeframe.allCases.map(\.id)).count, 3)
    XCTAssertEqual(Set(BACTimeframe.allCases.map(\.label)).count, 3)
    XCTAssertEqual(Set(BACTimeframe.allCases.map(\.spokenLabel)).count, 3)
  }
}
