import XCTest
import CoreLocation
@testable import BeerParty

@MainActor
final class LocationTrackingPlanTests: XCTestCase {

  private let allStatuses: [CLAuthorizationStatus] = [
    .notDetermined, .restricted, .denied, .authorizedWhenInUse, .authorizedAlways,
  ]

  func testAsksForPermissionWhenNeverAsked() {
    XCTAssertEqual(
      LocationTrackingPlan.step(wantsTracking: true, status: .notDetermined),
      .askPermission
    )
  }

  // The bug this replaces: after the user tapped "Allow", nothing started.
  func testStartsOncePermissionIsGiven() {
    XCTAssertEqual(
      LocationTrackingPlan.step(wantsTracking: true, status: .authorizedWhenInUse),
      .start
    )
    XCTAssertEqual(
      LocationTrackingPlan.step(wantsTracking: true, status: .authorizedAlways),
      .start
    )
  }

  func testStopsWhenPermissionIsRefused() {
    XCTAssertEqual(LocationTrackingPlan.step(wantsTracking: true, status: .denied), .stop)
    XCTAssertEqual(LocationTrackingPlan.step(wantsTracking: true, status: .restricted), .stop)
  }

  func testNeverStartsOrAsksWhenSharingIsOff() {
    for status in allStatuses {
      XCTAssertEqual(LocationTrackingPlan.step(wantsTracking: false, status: status), .stop)
    }
  }

  func testSettingsHintOnlyWhenSharingIsOnAndPermissionRefused() {
    XCTAssertTrue(LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: .denied))
    XCTAssertTrue(LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: .restricted))

    XCTAssertFalse(LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: .notDetermined))
    XCTAssertFalse(LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: .authorizedWhenInUse))
    XCTAssertFalse(LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: .authorizedAlways))

    for status in allStatuses {
      XCTAssertFalse(LocationTrackingPlan.needsSettingsHint(wantsTracking: false, status: status))
    }
  }

  // MARK: "Precise Location" off (U21)

  func testPreciseHintWhenSharingIsOnAndAllowedButOnlyRoughly() {
    XCTAssertTrue(LocationTrackingPlan.needsPreciseHint(
      wantsTracking: true, status: .authorizedWhenInUse, accuracy: .reducedAccuracy
    ))
    XCTAssertTrue(LocationTrackingPlan.needsPreciseHint(
      wantsTracking: true, status: .authorizedAlways, accuracy: .reducedAccuracy
    ))
  }

  func testNoPreciseHintWithExactPositions() {
    for status in allStatuses {
      XCTAssertFalse(LocationTrackingPlan.needsPreciseHint(
        wantsTracking: true, status: status, accuracy: .fullAccuracy
      ))
    }
  }

  func testNoPreciseHintWhileSharingIsOff() {
    for status in allStatuses {
      XCTAssertFalse(LocationTrackingPlan.needsPreciseHint(
        wantsTracking: false, status: status, accuracy: .reducedAccuracy
      ))
    }
  }

  // Without any permission the other hint says what to do; before the
  // question was answered there is nothing to say yet. Never both lines.
  func testNoPreciseHintWithoutPermission() {
    for status in [CLAuthorizationStatus.notDetermined, .denied, .restricted] {
      XCTAssertFalse(LocationTrackingPlan.needsPreciseHint(
        wantsTracking: true, status: status, accuracy: .reducedAccuracy
      ))
    }
    for status in allStatuses {
      for accuracy in [CLAccuracyAuthorization.fullAccuracy, .reducedAccuracy] {
        let both = LocationTrackingPlan.needsSettingsHint(wantsTracking: true, status: status)
          && LocationTrackingPlan.needsPreciseHint(wantsTracking: true, status: status, accuracy: accuracy)
        XCTAssertFalse(both)
      }
    }
  }

  func testThePreciseHintNamesTheSwitchAndWhereItIs() {
    XCTAssertTrue(LocationTrackingPlan.preciseHint.contains("Precise Location"))
    XCTAssertTrue(LocationTrackingPlan.preciseHint.contains("Settings"))
  }
}
