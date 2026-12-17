import XCTest
@testable import BeerParty

@MainActor
final class LobbyLocationSharingTests: XCTestCase {

  private func loaded(foreground: Bool = true, background: Bool = false) -> LobbyLocationSharing {
    var sharing = LobbyLocationSharing()
    sharing.use(LocationSharingSettings(shareForeground: foreground, shareBackground: background))
    return sharing
  }

  func testNothingIsSharedOrKnownAtFirst() {
    let sharing = LobbyLocationSharing()

    XCTAssertFalse(sharing.sharesInForeground)
    XCTAssertFalse(sharing.sharesInBackground)
    XCTAssertFalse(sharing.hasSettings)
    XCTAssertFalse(sharing.hasEndedSharing)
    XCTAssertFalse(sharing.isLeavingLobby)
    XCTAssertFalse(sharing.isPausedAfterHome)
    XCTAssertNil(sharing.lastUploadAt)
    XCTAssertFalse(sharing.mayUpload(continuesLiveUpdates: true))
  }

  func testLoadedSettingsSetBothSwitches() {
    let sharing = loaded(foreground: true, background: true)

    XCTAssertTrue(sharing.sharesInForeground)
    XCTAssertTrue(sharing.sharesInBackground)
    XCTAssertTrue(sharing.hasSettings)
  }

  // The settings are read; nobody tapped. A failed upload is then not
  // worth a line.
  func testLoadedSettingsDoNotMakeTheNextUploadTheUsersOwn() {
    var sharing = loaded(foreground: true)

    XCTAssertEqual(sharing.beginUpload(isResend: false), .automatic)
  }

  func testTheBackgroundSwitchGoesOffWithTheForegroundSwitch() {
    var sharing = loaded(foreground: true, background: true)
    XCTAssertTrue(sharing.backgroundToSave)

    sharing.sharesInForeground = false
    // Not saved as "on" even before the switch itself is put back.
    XCTAssertFalse(sharing.backgroundToSave)
    sharing.alignBackgroundSwitch()

    XCTAssertFalse(sharing.sharesInBackground)
  }

  func testTheBackgroundSwitchStaysWhileTheForegroundSwitchIsOn() {
    var sharing = loaded(foreground: true, background: true)

    sharing.alignBackgroundSwitch()

    XCTAssertTrue(sharing.sharesInBackground)
  }

  func testSwitchesSetByHandAreKnownOnceSaved() {
    var sharing = LobbyLocationSharing()
    sharing.sharesInForeground = true
    XCTAssertFalse(sharing.hasSettings)

    sharing.preferenceSaved()

    XCTAssertTrue(sharing.hasSettings)
  }

  func testOnlyTheFirstUploadAfterSwitchingOnReportsAFailure() {
    var sharing = LobbyLocationSharing()
    sharing.sharesInForeground = true
    sharing.preferenceSaved()

    XCTAssertEqual(sharing.beginUpload(isResend: false), .userAction)
    XCTAssertEqual(sharing.beginUpload(isResend: false), .automatic)
    XCTAssertEqual(sharing.beginUpload(isResend: true), .timer)
  }

  func testSwitchingOffDoesNotMakeTheNextUploadTheUsersOwn() {
    var sharing = loaded(foreground: true)
    sharing.sharesInForeground = false
    sharing.preferenceSaved()

    XCTAssertEqual(sharing.beginUpload(isResend: true), .timer)
  }

  func testTrackingFollowsTheSwitches() {
    XCTAssertEqual(
      loaded(foreground: true, background: false).trackingStep(continuesLiveUpdates: true),
      .start(allowsBackground: false)
    )
    XCTAssertEqual(
      loaded(foreground: true, background: true).trackingStep(continuesLiveUpdates: true),
      .start(allowsBackground: true)
    )
    XCTAssertEqual(
      loaded(foreground: false).trackingStep(continuesLiveUpdates: true),
      .stopAndClear
    )
  }

  func testSharingEndsWhenTheLobbysLiveUpdatesAreOver() {
    XCTAssertEqual(
      loaded(foreground: true).trackingStep(continuesLiveUpdates: false),
      .endSharing
    )
    XCTAssertEqual(
      loaded(foreground: false).trackingStep(continuesLiveUpdates: false),
      .endSharing
    )
  }

  func testWhileLeavingNothingIsStartedOrCleared() {
    var sharing = loaded(foreground: true)
    sharing.beginLeaving()

    XCTAssertTrue(sharing.isLeavingLobby)
    XCTAssertEqual(sharing.trackingStep(continuesLiveUpdates: true), .stopWithoutClearing)
    // Leaving comes before everything else.
    XCTAssertEqual(sharing.trackingStep(continuesLiveUpdates: false), .stopWithoutClearing)
    XCTAssertFalse(sharing.mayUpload(continuesLiveUpdates: true))
  }

  func testAFailedLeaveSharesAgainAsTheSwitchesSay() {
    var sharing = loaded(foreground: true, background: true)
    sharing.beginLeaving()

    sharing.leavingFailed()

    XCTAssertFalse(sharing.isLeavingLobby)
    XCTAssertEqual(sharing.trackingStep(continuesLiveUpdates: true), .start(allowsBackground: true))
    XCTAssertTrue(sharing.mayUpload(continuesLiveUpdates: true))
  }

  func testMadeItHomePausesSharingThatWasOn() {
    var sharing = loaded(foreground: true)

    XCTAssertTrue(sharing.madeItHome())

    XCTAssertTrue(sharing.isPausedAfterHome)
    XCTAssertTrue(sharing.showsPausedHint)
    // The switch still shows the saved setting.
    XCTAssertTrue(sharing.sharesInForeground)
    XCTAssertFalse(sharing.mayUpload(continuesLiveUpdates: true))
    // Also a pull-to-refresh does not start it again.
    XCTAssertEqual(sharing.trackingStep(continuesLiveUpdates: true), .endSharing)
  }

  func testMadeItHomeHasNothingToEndWhenSharingIsOff() {
    var sharing = loaded(foreground: false)

    XCTAssertFalse(sharing.madeItHome())

    XCTAssertFalse(sharing.isPausedAfterHome)
    XCTAssertFalse(sharing.showsPausedHint)
  }

  func testMadeItHomeEndsSharingOnlyOnce() {
    var sharing = loaded(foreground: true)
    _ = sharing.madeItHome()

    XCTAssertFalse(sharing.madeItHome())
    XCTAssertTrue(sharing.isPausedAfterHome)
  }

  func testSwitchingByHandSharesAgainAfterMadeItHome() {
    var sharing = loaded(foreground: true)
    _ = sharing.madeItHome()

    sharing.foregroundSwitchChanged()

    XCTAssertFalse(sharing.isPausedAfterHome)
    XCTAssertFalse(sharing.showsPausedHint)
    XCTAssertEqual(sharing.trackingStep(continuesLiveUpdates: true), .start(allowsBackground: false))
  }

  func testTheStoredPositionIsClearedOncePerSharing() {
    var sharing = loaded(foreground: true)
    sharing.trackingStarted()

    XCTAssertTrue(sharing.beginEndingSharing())
    XCTAssertFalse(sharing.beginEndingSharing())
    XCTAssertTrue(sharing.hasEndedSharing)
    XCTAssertFalse(sharing.mayUpload(continuesLiveUpdates: true))
  }

  func testAFailedClearingIsTriedAgain() {
    var sharing = loaded(foreground: true)
    _ = sharing.beginEndingSharing()

    sharing.endingSharingFailed()

    XCTAssertTrue(sharing.beginEndingSharing())
  }

  func testStartingTrackingAgainAllowsUploadsAndALaterClearing() {
    var sharing = loaded(foreground: true)
    _ = sharing.beginEndingSharing()

    sharing.trackingStarted()

    XCTAssertFalse(sharing.hasEndedSharing)
    XCTAssertTrue(sharing.mayUpload(continuesLiveUpdates: true))
    XCTAssertTrue(sharing.beginEndingSharing())
  }

  func testUploadsNeedTheSwitchAndALiveLobby() {
    XCTAssertTrue(loaded(foreground: true).mayUpload(continuesLiveUpdates: true))
    XCTAssertFalse(loaded(foreground: true).mayUpload(continuesLiveUpdates: false))
    XCTAssertFalse(loaded(foreground: false).mayUpload(continuesLiveUpdates: true))
  }

  func testTheTimeOfTheLastUploadIsKept() {
    var sharing = loaded(foreground: true)
    let time = Date(timeIntervalSince1970: 1_800_000_000)

    sharing.uploaded(at: time)

    XCTAssertEqual(sharing.lastUploadAt, time)
  }
}
