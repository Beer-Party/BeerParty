import XCTest
@testable import BeerParty

@MainActor
final class QuickAddAccessibilityTests: XCTestCase {

  func testBeerSaysWhatATapAddsAndHowMuch() {
    XCTAssertEqual(QuickAddDrinkPreset.beer.accessibilityLabel, "Add Beer, 330 millilitres, 5 percent")
  }

  func testWineAndShot() {
    XCTAssertEqual(QuickAddDrinkPreset.wine.accessibilityLabel, "Add Wine, 150 millilitres, 12 percent")
    XCTAssertEqual(QuickAddDrinkPreset.shot.accessibilityLabel, "Add Shot, 44 millilitres, 40 percent")
  }

  func testWaterHasNoPercent() {
    XCTAssertEqual(QuickAddDrinkPreset.water.accessibilityLabel, "Add Water, 250 millilitres")
  }

  func testACustomDrinkIsReadWithItsOwnNameAndAmounts() throws {
    let custom = try XCTUnwrap(QuickAddDrinkPreset.custom(name: " Gin Tonic ", volumeMl: 200, abv: 12.5))
    XCTAssertEqual(custom.accessibilityLabel, "Add Gin Tonic, 200 millilitres, 12.5 percent")
  }

  func testWholeNumbersAreReadWithoutADecimalPoint() {
    let preset = QuickAddDrinkPreset(id: "custom", name: "Cider", volumeMl: 500.0, abv: 4.0)
    XCTAssertEqual(preset.accessibilityLabel, "Add Cider, 500 millilitres, 4 percent")
  }

  func testOneMillilitreIsSingular() {
    let preset = QuickAddDrinkPreset(id: "custom", name: "Drop", volumeMl: 1, abv: 0)
    XCTAssertEqual(preset.accessibilityLabel, "Add Drop, 1 millilitre")
  }

  func testTheFourStandardDrinksEachHaveTheirOwnPicture() {
    let emoji = QuickAddDrinkPreset.defaults.compactMap(\.emoji)
    XCTAssertEqual(emoji, ["🍺", "🍷", "🥃", "💧"])
  }

  func testACustomDrinkHasNoPicture() throws {
    let custom = try XCTUnwrap(QuickAddDrinkPreset.custom(name: "Gin Tonic", volumeMl: 200, abv: 12.5))
    XCTAssertNil(custom.emoji)
  }

  // The lobby screen draws its buttons from this list; the amounts are the
  // ones the buttons have always added.
  func testTheStandardDrinksKeepTheirAmounts() {
    let amounts = QuickAddDrinkPreset.defaults.map { "\($0.name) \(Int($0.volumeMl)) \(Int($0.abv))" }
    XCTAssertEqual(amounts, ["Beer 330 5", "Wine 150 12", "Shot 44 40", "Water 250 0"])
  }
}
