import XCTest
@testable import BeerParty

@MainActor
final class RequirementsTourTests: XCTestCase {

  func testThereAreThreePagesWithTheThreePromises() {
    XCTAssertEqual(RequirementsTour.pages.map(\.id), [0, 1, 2])
    XCTAssertEqual(RequirementsTour.pages.map(\.promise), [
      "I will not drink and drive.",
      "I will not become a danger to myself or others by way of overintoxication.",
      "I will look after other members within my lobby and ensure their safety."
    ])
    for page in RequirementsTour.pages {
      XCTAssertFalse(page.title.isEmpty)
      XCTAssertFalse(page.symbol.isEmpty)
      XCTAssertEqual(page.sideSymbols.count, 3)
    }
  }

  func testThreeTapsGoThroughThePagesAndOnlyTheThirdFinishes() {
    var tour = RequirementsTour()
    XCTAssertEqual(tour.page, 0)
    XCTAssertEqual(tour.progressLabel, "1 of 3")
    XCTAssertEqual(tour.buttonTitle, "I promise")

    XCTAssertFalse(tour.confirmCurrentPage())
    XCTAssertEqual(tour.page, 1)
    XCTAssertEqual(tour.buttonTitle, "I promise")

    XCTAssertFalse(tour.confirmCurrentPage())
    XCTAssertEqual(tour.page, 2)
    XCTAssertEqual(tour.progressLabel, "3 of 3")
    XCTAssertTrue(tour.nextTapFinishes)
    XCTAssertEqual(tour.buttonTitle, "I promise. Let's go")
    XCTAssertFalse(tour.allPromised)

    XCTAssertTrue(tour.confirmCurrentPage())
    XCTAssertTrue(tour.allPromised)
  }

  func testSwipingToTheLastPageDoesNotSkipThePromisesBeforeIt() {
    var tour = RequirementsTour()
    tour.page = 2
    XCTAssertFalse(tour.nextTapFinishes)
    XCTAssertEqual(tour.buttonTitle, "I promise")

    // The tap counts for the last page and leads back to the first one open.
    XCTAssertFalse(tour.confirmCurrentPage())
    XCTAssertEqual(tour.page, 0)
    XCTAssertEqual(tour.promised, [2])

    XCTAssertFalse(tour.confirmCurrentPage())
    XCTAssertEqual(tour.page, 1)
    XCTAssertTrue(tour.nextTapFinishes)

    XCTAssertTrue(tour.confirmCurrentPage())
    XCTAssertTrue(tour.allPromised)
  }

  func testOnAPageAlreadyPromisedTheButtonLeadsOn() {
    var tour = RequirementsTour()
    _ = tour.confirmCurrentPage()
    tour.page = 0

    XCTAssertEqual(tour.buttonTitle, "Next")
    XCTAssertFalse(tour.confirmCurrentPage())
    XCTAssertEqual(tour.page, 1)
    XCTAssertEqual(tour.promised, [0])
  }
}
