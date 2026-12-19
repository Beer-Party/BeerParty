import Foundation
import CoreLocation
import Combine

@MainActor
final class LocationTrackingService: NSObject, ObservableObject {
  @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
  /// Whether iOS gives the app exact positions, or only the wide area a
  /// user gets with "Precise Location" switched off for the app.
  @Published private(set) var accuracyAuthorization: CLAccuracyAuthorization = .fullAccuracy
  @Published private(set) var lastLocation: CLLocation?

  var onLocationUpdate: ((CLLocation) -> Void)?

  private let manager = CLLocationManager()
  // True from startTracking until stopTracking: the user wants updates, whether or
  // not permission has been given yet.
  private var wantsTracking = false
  private var wantsBackground = false

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
    manager.distanceFilter = 25
    // Not paused by iOS: after a pause (a member sitting at a table for a
    // while) iOS does not start the updates again by itself, and nothing in
    // the app would, so sharing ended there for the night and the walk home
    // was never shown. The 25-metre filter above already keeps the number of
    // updates, and uploads, low while nobody moves.
    manager.pausesLocationUpdatesAutomatically = false
    authorizationStatus = manager.authorizationStatus
    accuracyAuthorization = manager.accuracyAuthorization
  }

  func startTracking(allowsBackground: Bool) {
    manager.allowsBackgroundLocationUpdates = allowsBackground
    wantsTracking = true
    wantsBackground = allowsBackground
    applyTrackingPlan(mayAskPermission: true)
  }

  func stopTracking() {
    manager.stopUpdatingLocation()
    wantsTracking = false
    // The position is re-sent while sharing is on (LocationResend). Forget it
    // here so a position from before sharing was switched off is never sent
    // after it is switched on again; iOS gives a fresh one on start.
    lastLocation = nil
  }

  // Starts or stops updates for the current permission. The permission callback
  // calls this too, so updates begin as soon as the user taps "Allow".
  private func applyTrackingPlan(mayAskPermission: Bool) {
    let status = manager.authorizationStatus
    switch LocationTrackingPlan.step(wantsTracking: wantsTracking, status: status) {
    case .askPermission:
      if mayAskPermission {
        manager.requestWhenInUseAuthorization()
      }
    case .start:
      if mayAskPermission, wantsBackground, status == .authorizedWhenInUse {
        manager.requestAlwaysAuthorization()
      }
      manager.startUpdatingLocation()
    case .stop:
      // Keeps wantsTracking, so sharing resumes if permission is given later in
      // Settings while the toggle is still on.
      manager.stopUpdatingLocation()
      // No updates are coming any more (permission was taken away), so the
      // last position is no longer "where the member is". Forget it, or the
      // re-send (LocationResend) would go on uploading it as if it were live.
      lastLocation = nil
    }
  }
}

extension LocationTrackingService: CLLocationManagerDelegate {
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    Task { @MainActor in
      authorizationStatus = manager.authorizationStatus
      // The same call reports a changed "Precise Location" switch.
      accuracyAuthorization = manager.accuracyAuthorization
      if wantsTracking {
        applyTrackingPlan(mayAskPermission: false)
      }
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    Task { @MainActor in
      // The newest position that is exact and fresh enough to be shown as
      // "here, now" (PositionQuality). One that is not is dropped here, so
      // that neither the upload nor the re-send (which uses `lastLocation`)
      // ever holds it.
      let now = Date()
      guard let latest = locations.last(where: { location in
        PositionQuality.mayBeShared(
          horizontalAccuracy: location.horizontalAccuracy,
          timestamp: location.timestamp,
          now: now
        )
      }) else { return }
      lastLocation = latest
      onLocationUpdate?(latest)
    }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    // Keep silent for transient location errors to avoid noisy UI.
  }
}
