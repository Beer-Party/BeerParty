import XCTest
@testable import BeerParty

@MainActor
final class ProfileFormSaveTests: XCTestCase {

  func testFirstTimeSetupMayAlwaysSave() {
    // There is no saved profile to lose; the request for one fails by design.
    XCTAssertTrue(ProfileFormSave.maySave(isEditingExisting: false, load: .loading))
    XCTAssertTrue(ProfileFormSave.maySave(isEditingExisting: false, load: .failed))
    XCTAssertTrue(ProfileFormSave.maySave(isEditingExisting: false, load: .loaded))
  }

  func testEditingMaySaveOnlyAFormFilledFromTheSavedProfile() {
    XCTAssertTrue(ProfileFormSave.maySave(isEditingExisting: true, load: .loaded))
    XCTAssertFalse(ProfileFormSave.maySave(isEditingExisting: true, load: .loading))
    XCTAssertFalse(ProfileFormSave.maySave(isEditingExisting: true, load: .failed))
  }

  func testTryAgainIsOfferedOnlyWhenEditingAndTheLoadFailed() {
    XCTAssertTrue(ProfileFormSave.offersRetry(isEditingExisting: true, load: .failed))
    XCTAssertFalse(ProfileFormSave.offersRetry(isEditingExisting: true, load: .loading))
    XCTAssertFalse(ProfileFormSave.offersRetry(isEditingExisting: true, load: .loaded))
    XCTAssertFalse(ProfileFormSave.offersRetry(isEditingExisting: false, load: .failed))
  }

  func testTheMessageSaysWhatToDoAndNoLongerOffersToCreateAProfile() {
    XCTAssertTrue(ProfileFormSave.loadFailedMessage.hasPrefix("Couldn't load your profile"))
    XCTAssertTrue(ProfileFormSave.loadFailedMessage.contains("try again"))
    XCTAssertFalse(ProfileFormSave.loadFailedMessage.contains("create"))
  }
}
