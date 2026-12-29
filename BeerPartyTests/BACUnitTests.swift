import XCTest
@testable import BeerParty

@MainActor
final class BACUnitTests: XCTestCase {

  // MARK: - Which unit for which region

  func testPercentWhereTheLimitIsKnownAsAPercentage() {
    for region in ["US", "CA", "GB", "AU", "NZ"] {
      XCTAssertEqual(BACUnit.forRegion(region), .percent, region)
    }
  }

  func testPerMilleElsewhere() {
    for region in ["DE", "FR", "RU", "SE", "NL", "CH", "AT", "IT", "ES", "PL"] {
      XCTAssertEqual(BACUnit.forRegion(region), .perMille, region)
    }
  }

  func testAnUnknownRegionIsPerMille() {
    XCTAssertEqual(BACUnit.forRegion(nil), .perMille)
    XCTAssertEqual(BACUnit.forRegion(""), .perMille)
    XCTAssertEqual(BACUnit.forRegion("001"), .perMille)
  }

  func testTheRegionCodeMayBeInSmallLetters() {
    XCTAssertEqual(BACUnit.forRegion("us"), .percent)
    XCTAssertEqual(BACUnit.forRegion("de"), .perMille)
  }

  func testTheCurrentUnitIsTheOneOfThePhonesRegion() {
    XCTAssertEqual(BACUnit.current, BACUnit.forRegion(Locale.current.region?.identifier))
  }

  // MARK: - The number

  func testPerMilleIsTheValueItself() {
    XCTAssertEqual(BACUnit.perMille.value(fromPerMille: 0.8), 0.8, accuracy: 1e-12)
  }

  func testPercentIsATenth() {
    XCTAssertEqual(BACUnit.percent.value(fromPerMille: 0.8), 0.08, accuracy: 1e-12)
    XCTAssertEqual(BACUnit.percent.value(fromPerMille: 0), 0, accuracy: 1e-12)
  }

  // MARK: - Written

  func testPerMilleIsWrittenAsBefore() {
    XCTAssertEqual(BACUnit.perMille.text(fromPerMille: 0.8), "0.80‰")
    XCTAssertEqual(BACUnit.perMille.text(fromPerMille: 1.234), "1.23‰")
    XCTAssertEqual(BACUnit.perMille.text(fromPerMille: 0), "0.00‰")
  }

  func testPercentHasThreeDecimals() {
    XCTAssertEqual(BACUnit.percent.text(fromPerMille: 0.8), "0.080%")
    XCTAssertEqual(BACUnit.percent.text(fromPerMille: 1.234), "0.123%")
    XCTAssertEqual(BACUnit.percent.text(fromPerMille: 0), "0.000%")
  }

  func testBothUnitsShowTheSameDigits() {
    // Three decimals of a percentage hold what two decimals of per mille
    // hold; nothing is lost by the other unit.
    XCTAssertEqual(BACUnit.perMille.text(fromPerMille: 0.47), "0.47‰")
    XCTAssertEqual(BACUnit.percent.text(fromPerMille: 0.47), "0.047%")
  }

  func testThePointOnTheGraphHasOneMoreDecimal() {
    XCTAssertEqual(BACUnit.perMille.preciseText(fromPerMille: 0.803), "0.803‰")
    XCTAssertEqual(BACUnit.percent.preciseText(fromPerMille: 0.803), "0.0803%")
  }

  // MARK: - Spoken

  func testSpokenForms() {
    XCTAssertEqual(BACUnit.perMille.spokenText(fromPerMille: 0.8), "0.80 per mille")
    XCTAssertEqual(BACUnit.percent.spokenText(fromPerMille: 0.8), "0.080 percent")
  }
}
