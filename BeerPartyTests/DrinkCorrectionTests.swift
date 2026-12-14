import XCTest
@testable import BeerParty

@MainActor
final class DrinkCorrectionTests: XCTestCase {

  private func drink(name: String = "Beer", volumeMl: Double = 330, abv: Double = 5) -> LobbyDrink {
    LobbyDrink(
      id: UUID(),
      userId: UUID(),
      name: name,
      volumeMl: volumeMl,
      abv: abv,
      consumedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )
  }

  func testNothingIsOpenOrBusyAtFirst() {
    let correction = DrinkCorrection()
    XCTAssertNil(correction.editing)
    XCTAssertFalse(correction.isSaving)
    XCTAssertNil(correction.deletingID)
    XCTAssertFalse(correction.isBusy)
  }

  func testEditOpensTheSheetFilledInWithTheDrink() {
    var correction = DrinkCorrection()
    let beer = drink()

    correction.begin(beer)

    XCTAssertEqual(correction.editing, beer)
    XCTAssertEqual(correction.draft, DrinkDraft(editing: beer))
    XCTAssertFalse(correction.isBusy)
  }

  func testASecondEditDoesNotKeepWhatWasTypedForTheFirst() {
    var correction = DrinkCorrection()
    correction.begin(drink())
    correction.draft.name = "Something else"
    correction.close()

    let wine = drink(name: "Wine", volumeMl: 150, abv: 12)
    correction.begin(wine)

    XCTAssertEqual(correction.draft, DrinkDraft(editing: wine))
  }

  func testSaveSendsWhatWasTypedTrimmedAndAsItWillBeStored() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)
    correction.draft.name = "  Stout "
    correction.draft.volumeText = "499,6"
    correction.draft.abvText = "100"

    let step = correction.save(beer, canModify: true)

    XCTAssertEqual(
      step,
      .send(DrinkCorrection.Changes(drinkID: beer.id, name: "Stout", volumeMl: 500, abv: 99.99))
    )
    XCTAssertTrue(correction.isSaving)
    XCTAssertTrue(correction.isBusy)
    XCTAssertEqual(correction.editing, beer, "the sheet stays open while saving")
  }

  func testSaveAfterTheFifteenMinutesClosesTheSheetAndSaysWhy() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)

    let step = correction.save(beer, canModify: false)

    XCTAssertEqual(
      step,
      .refused(message: "Drinks can only be edited within 15 minutes of being added.")
    )
    XCTAssertNil(correction.editing)
    XCTAssertFalse(correction.isBusy)
  }

  func testSaveWithoutANumberDoesNothing() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)
    correction.draft.volumeText = "a lot"

    XCTAssertEqual(correction.save(beer, canModify: true), .incomplete)
    XCTAssertFalse(correction.isSaving)
    XCTAssertEqual(correction.editing, beer)
  }

  func testASavedEditClosesTheSheetAndStaysBusyUntilFinished() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)
    _ = correction.save(beer, canModify: true)

    correction.saved()
    XCTAssertNil(correction.editing)
    XCTAssertTrue(correction.isBusy)

    correction.finishSaving()
    XCTAssertFalse(correction.isBusy)
  }

  func testAFailedSaveKeepsTheSheetAndWhatWasTyped() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)
    correction.draft.name = "Stout"
    _ = correction.save(beer, canModify: true)

    correction.finishSaving()

    XCTAssertEqual(correction.editing, beer)
    XCTAssertEqual(correction.draft.name, "Stout")
    XCTAssertFalse(correction.isBusy)
  }

  func testClosingTheSheetDoesNotEndASaveThatIsOnItsWay() {
    var correction = DrinkCorrection()
    let beer = drink()
    correction.begin(beer)
    _ = correction.save(beer, canModify: true)

    correction.close()

    XCTAssertNil(correction.editing)
    XCTAssertTrue(correction.isSaving)
  }

  func testDeleteMarksTheDrinkUntilFinished() {
    var correction = DrinkCorrection()
    let beer = drink()

    XCTAssertTrue(correction.beginDeleting(beer, canModify: true))
    XCTAssertEqual(correction.deletingID, beer.id)
    XCTAssertTrue(correction.isBusy)

    correction.finishDeleting()
    XCTAssertNil(correction.deletingID)
    XCTAssertFalse(correction.isBusy)
  }

  func testDeleteAfterTheFifteenMinutesIsRefused() {
    var correction = DrinkCorrection()

    XCTAssertFalse(correction.beginDeleting(drink(), canModify: false))
    XCTAssertNil(correction.deletingID)
    XCTAssertFalse(correction.isBusy)
    XCTAssertEqual(
      DrinkCorrection.deleteRefusal,
      "Drinks can only be deleted within 15 minutes of being added."
    )
  }
}
