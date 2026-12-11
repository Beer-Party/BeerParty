import XCTest
@testable import BeerParty

@MainActor
final class LocationSettingsLoadTests: XCTestCase {

  private let sharing = LocationSharingSettings(shareForeground: true, shareBackground: true)
  private let notSharing = LocationSharingSettings(shareForeground: false, shareBackground: false)

  func testLoadedSettingsAreUsedOnTheFirstLoad() {
    XCTAssertEqual(
      LocationSettingsLoad.step(loaded: sharing, hasEarlierSettings: false),
      .use(sharing)
    )
  }

  func testLoadedSettingsReplaceEarlierOnes() {
    // Sharing was switched off on another screen in the meantime.
    XCTAssertEqual(
      LocationSettingsLoad.step(loaded: notSharing, hasEarlierSettings: true),
      .use(notSharing)
    )
  }

  func testAFailedReloadKeepsTheEarlierSettings() {
    // Pull-to-refresh with a weak signal must not end the sharing.
    XCTAssertEqual(
      LocationSettingsLoad.step(loaded: nil, hasEarlierSettings: true),
      .keepEarlier
    )
  }

  func testAFailedFirstLoadIsUnknownNotOff() {
    XCTAssertEqual(
      LocationSettingsLoad.step(loaded: nil, hasEarlierSettings: false),
      .unknown
    )
  }

  func testTrackingIsOnlyTouchedWhenTheSettingsAreKnown() {
    XCTAssertTrue(LocationSettingsLoad.Step.use(sharing).appliesToTracking)
    XCTAssertTrue(LocationSettingsLoad.Step.use(notSharing).appliesToTracking)
    XCTAssertTrue(LocationSettingsLoad.Step.keepEarlier.appliesToTracking)
    XCTAssertFalse(LocationSettingsLoad.Step.unknown.appliesToTracking)
  }

  func testTheMessageSaysHowToTryAgain() {
    XCTAssertEqual(
      LocationSettingsLoad.unknownMessage,
      "Couldn't load your location setting. Pull down to try again."
    )
  }
}
