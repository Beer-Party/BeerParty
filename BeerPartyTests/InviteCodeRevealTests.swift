import XCTest
@testable import BeerParty

@MainActor
final class InviteCodeRevealTests: XCTestCase {

  func testNothingIsShownAtFirst() {
    let reveal = InviteCodeReveal()
    XCTAssertFalse(reveal.isFetching)
    XCTAssertNil(reveal.shown)
    XCTAssertNil(reveal.shareable)
  }

  func testFetchingShowsNoCodeYet() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    XCTAssertTrue(reveal.isFetching)
    XCTAssertNil(reveal.shown)
    XCTAssertNil(reveal.shareable)
  }

  func testAFetchedCodeIsShownAndCanBeShared() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    _ = reveal.show("beer42")
    XCTAssertFalse(reveal.isFetching)
    XCTAssertEqual(reveal.shown, "beer42")
    XCTAssertEqual(reveal.shareable, "beer42")
  }

  func testAfterTheTenSecondsTheCodeIsHiddenButCanStillBeShared() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    let showing = reveal.show("beer42")
    reveal.hide(showing: showing)
    XCTAssertNil(reveal.shown)
    XCTAssertEqual(reveal.shareable, "beer42")
  }

  func testTheTenSecondsOfAnEarlierTapDoNotHideALaterShowing() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    let first = reveal.show("beer42")
    reveal.beginFetching()
    let second = reveal.show("beer42")
    XCTAssertNotEqual(first, second)

    reveal.hide(showing: first)
    XCTAssertEqual(reveal.shown, "beer42")

    reveal.hide(showing: second)
    XCTAssertNil(reveal.shown)
  }

  func testAFailedFetchKeepsWhatWasFetchedBefore() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    let showing = reveal.show("beer42")
    reveal.hide(showing: showing)

    reveal.beginFetching()
    reveal.fetchFailed()
    XCTAssertFalse(reveal.isFetching)
    XCTAssertNil(reveal.shown)
    XCTAssertEqual(reveal.shareable, "beer42")
  }

  func testAFailedFirstFetchLeavesNothingToShare() {
    var reveal = InviteCodeReveal()
    reveal.beginFetching()
    reveal.fetchFailed()
    XCTAssertFalse(reveal.isFetching)
    XCTAssertNil(reveal.shown)
    XCTAssertNil(reveal.shareable)
  }

  func testTheCodeStaysForTenSeconds() {
    XCTAssertEqual(InviteCodeReveal.window, 10)
  }
}
