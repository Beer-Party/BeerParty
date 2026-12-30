import XCTest
@testable import BeerParty

@MainActor
final class QuickAddRepeatTests: XCTestCase {

  private let start = Date(timeIntervalSince1970: 1_800_000_000)

  private func tap(_ preset: QuickAddDrinkPreset, secondsAgo: TimeInterval) -> QuickAddRepeat.Tap {
    QuickAddRepeat.Tap(presetID: preset.id, at: start.addingTimeInterval(-secondsAgo))
  }

  /// Runs the test body against a throwaway store, never the real app group.
  private func withTemporaryDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let suiteName = "QuickAddRepeatTests.\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    defer { defaults.removePersistentDomain(forName: suiteName) }
    try body(defaults)
  }

  func testTheFirstTapIsNoRepeat() {
    XCTAssertFalse(QuickAddRepeat.isRepeat(last: nil, preset: .beer, now: start))
  }

  func testTheSameButtonAMomentLaterIsARepeat() {
    XCTAssertTrue(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: 0), preset: .beer, now: start))
    XCTAssertTrue(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: 1.2), preset: .beer, now: start))
    XCTAssertTrue(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: 4.9), preset: .beer, now: start))
  }

  // A real second beer, or a beer after the first one failed slowly.
  func testTheSameButtonAfterTheWindowIsANewDrink() {
    XCTAssertFalse(
      QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: QuickAddRepeat.window), preset: .beer, now: start)
    )
    XCTAssertFalse(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: 60), preset: .beer, now: start))
  }

  // A beer and a water for the table: two buttons, two drinks.
  func testAnotherButtonIsNeverARepeat() {
    XCTAssertFalse(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: 1), preset: .water, now: start))
  }

  // The clock was set back between two taps: the button must not stay dead
  // until the old time comes round again.
  func testANoteFromTheFutureIsNoRepeat() {
    XCTAssertFalse(QuickAddRepeat.isRepeat(last: tap(.beer, secondsAgo: -30), preset: .beer, now: start))
  }

  func testTheCustomButtonCountsLikeTheOthers() {
    let custom = QuickAddDrinkPreset(id: "custom", name: "Negroni", volumeMl: 90, abv: 24)
    XCTAssertTrue(QuickAddRepeat.isRepeat(last: tap(custom, secondsAgo: 2), preset: custom, now: start))
    XCTAssertFalse(QuickAddRepeat.isRepeat(last: tap(custom, secondsAgo: 2), preset: .shot, now: start))
  }

  func testTheAnswerNamesTheDrink() {
    XCTAssertEqual(QuickAddRepeat.message(for: .wine), "Wine was just added.")
  }

  func testANotedTapIsReadBackAsItWas() throws {
    try withTemporaryDefaults { defaults in
      XCTAssertNil(QuickAddRepeat.lastTap(in: defaults))

      let noted = tap(.shot, secondsAgo: 0.123456)
      QuickAddRepeat.note(noted, in: defaults)

      XCTAssertEqual(QuickAddRepeat.lastTap(in: defaults), noted)
    }
  }

  // The drink could not be sent: the next tap on the button is "try again".
  func testForgettingATapMakesTheNextOneNew() throws {
    try withTemporaryDefaults { defaults in
      let noted = tap(.beer, secondsAgo: 0)
      QuickAddRepeat.note(noted, in: defaults)

      QuickAddRepeat.forget(noted, in: defaults)

      XCTAssertNil(QuickAddRepeat.lastTap(in: defaults))
      XCTAssertFalse(
        QuickAddRepeat.isRepeat(last: QuickAddRepeat.lastTap(in: defaults), preset: .beer, now: start)
      )
    }
  }

  // Beer failed slowly while water was tapped: water's note stays.
  func testForgettingLeavesANewerTapAlone() throws {
    try withTemporaryDefaults { defaults in
      let beer = tap(.beer, secondsAgo: 3)
      let water = tap(.water, secondsAgo: 0)
      QuickAddRepeat.note(beer, in: defaults)
      QuickAddRepeat.note(water, in: defaults)

      QuickAddRepeat.forget(beer, in: defaults)

      XCTAssertEqual(QuickAddRepeat.lastTap(in: defaults), water)
    }
  }

  func testWithoutAStoreNothingIsNotedAndNothingIsARepeat() {
    QuickAddRepeat.note(tap(.beer, secondsAgo: 0), in: nil)
    QuickAddRepeat.forget(tap(.beer, secondsAgo: 0), in: nil)
    XCTAssertNil(QuickAddRepeat.lastTap(in: nil))
  }

  // The note holds a button's name and a time: no token, no lobby, no user.
  func testTheNoteHoldsNoAccountData() throws {
    let data = try JSONEncoder().encode(tap(.beer, secondsAgo: 0))
    let keys = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any]).keys.sorted()
    XCTAssertEqual(keys, ["at", "presetID"])
  }
}
