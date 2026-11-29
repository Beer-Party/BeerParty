import XCTest
@testable import BeerParty

@MainActor
final class DrinkAmountsTests: XCTestCase {

  // MARK: volume

  func testWholeMillilitresStayAsTheyAre() {
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(330), 330)
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(2000), 2000)
  }

  // The bug: 33.5 ml was sent as 33.5 and refused by the integer column.
  func testAFractionIsRoundedToTheNearestMillilitre() {
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(33.5), 34)
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(33.4), 33)
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(499.9), 500)
  }

  func testAVolumeAboveZeroNeverBecomesZero() {
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(0.4), 1)
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(0.01), 1)
  }

  // The "made it home" and "lobby closed" rows are saved with 0 ml.
  func testZeroStaysZero() {
    XCTAssertEqual(DrinkAmounts.storedVolumeMl(0), 0)
  }

  // Rounding must not carry a volume over the limit or hide one that is over it.
  func testRoundingKeepsTheVolumeLimitHonest() {
    XCTAssertTrue(DrinkInputLimits.allows(volumeMl: DrinkAmounts.storedVolumeMl(2000.4), abv: 5))
    XCTAssertFalse(DrinkInputLimits.allows(volumeMl: DrinkAmounts.storedVolumeMl(2000.6), abv: 5))
  }

  func testTheIntegerFormIsTheRoundedVolume() {
    XCTAssertEqual(DrinkAmounts.wholeMillilitres(33.5), 34)
    XCTAssertEqual(DrinkAmounts.wholeMillilitres(0), 0)
    XCTAssertNil(DrinkAmounts.wholeMillilitres(.infinity))
    XCTAssertNil(DrinkAmounts.wholeMillilitres(.nan))
  }

  // MARK: ABV

  func testAnOrdinaryAbvStaysAsItIs() {
    XCTAssertEqual(DrinkAmounts.storedAbv(0), 0)
    XCTAssertEqual(DrinkAmounts.storedAbv(4.7), 4.7, accuracy: 0.000_001)
    XCTAssertEqual(DrinkAmounts.storedAbv(40), 40)
  }

  func testAbvKeepsTwoDecimals() {
    XCTAssertEqual(DrinkAmounts.storedAbv(4.756), 4.76, accuracy: 0.000_001)
    XCTAssertEqual(DrinkAmounts.storedAbv(4.754), 4.75, accuracy: 0.000_001)
  }

  // The bug: ABV 100 passes the app's limit but not the column, which ends at 99.99.
  func testOneHundredPercentBecomesTheLargestValueTheColumnHolds() {
    XCTAssertEqual(DrinkAmounts.storedAbv(100), 99.99)
    XCTAssertEqual(DrinkAmounts.storedAbv(99.999), 99.99)
    XCTAssertEqual(DrinkAmounts.storedAbv(99.99), 99.99)
  }

  // A slip such as 400 must still be refused, not quietly saved as 99.99.
  func testAnAbvAboveTheLimitIsNotMadeToPass() {
    XCTAssertEqual(DrinkAmounts.storedAbv(400), 400)
    XCTAssertFalse(DrinkInputLimits.allows(volumeMl: 330, abv: DrinkAmounts.storedAbv(400)))
    XCTAssertFalse(DrinkInputLimits.allows(volumeMl: 330, abv: DrinkAmounts.storedAbv(100.5)))
  }

  // MARK: what is sent

  private func json<Request: Encodable>(_ request: Request) throws -> [String: Any] {
    let data = try JSONEncoder().encode(request)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
  }

  func testANewDrinkIsSentInWholeMillilitresAndBelowOneHundredPercent() throws {
    let request = CreateDrinkRequest(
      lobbyId: UUID(),
      userId: UUID(),
      name: "Absinthe",
      volumeMl: 33.5,
      abv: 100,
      consumedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )
    let object = try json(request)

    XCTAssertEqual(
      Set(object.keys),
      ["lobby_id", "user_id", "name", "volume_ml", "abv", "consumed_at"]
    )
    XCTAssertEqual(object["name"] as? String, "Absinthe")
    XCTAssertEqual(object["volume_ml"] as? Double, 34)
    XCTAssertEqual(try XCTUnwrap(object["abv"] as? Double), 99.99, accuracy: 0.000_001)
  }

  // The column is an integer: the number is written as a whole number, never
  // with a decimal point.
  func testTheVolumeIsWrittenWithoutADecimalPoint() throws {
    let request = UpdateDrinkRequest(name: "Shot", volumeMl: 43.6, abv: 40)
    let text = try XCTUnwrap(String(data: JSONEncoder().encode(request), encoding: .utf8))
    XCTAssertTrue(text.contains("\"volume_ml\":44"), text)
    XCTAssertFalse(text.contains("44."), text)
  }

  func testAnEditedDrinkIsSentTheSameWay() throws {
    let object = try json(UpdateDrinkRequest(name: "Shot", volumeMl: 43.6, abv: 99.999))
    XCTAssertEqual(Set(object.keys), ["name", "volume_ml", "abv"])
    XCTAssertEqual(object["volume_ml"] as? Double, 44)
    XCTAssertEqual(try XCTUnwrap(object["abv"] as? Double), 99.99, accuracy: 0.000_001)
  }

  // The system-event rows carry 0 ml and 0 %.
  func testAZeroRowIsSentAsZero() throws {
    let request = CreateDrinkRequest(
      lobbyId: UUID(),
      userId: UUID(),
      name: "__home__:Sam",
      volumeMl: 0,
      abv: 0,
      consumedAt: Date()
    )
    let object = try json(request)
    XCTAssertEqual(object["volume_ml"] as? Double, 0)
    XCTAssertEqual(object["abv"] as? Double, 0)
  }
}
