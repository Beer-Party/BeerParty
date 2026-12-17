import Foundation

/// Whether a position that iOS delivered is good enough to be put on the
/// lobby's map as "here, now". The first position after sharing is switched
/// on is often one iOS had kept from earlier, and indoors a position can
/// come from the mobile mast alone and be several hundred metres off. Such
/// a position is not shared: a member then has no pin for a moment instead
/// of a pin in the wrong street. No UI, no CoreLocation.
enum PositionQuality {
  /// The widest circle of uncertainty, in metres, that is still shared.
  /// Owners: raise it if members indoors too often have no pin.
  static let maxUncertaintyMeters: Double = 150

  /// How old a position may be when iOS hands it over, in seconds.
  static let maxAge: TimeInterval = 2 * 60

  /// - Parameters:
  ///   - horizontalAccuracy: `CLLocation.horizontalAccuracy`: the radius of
  ///     uncertainty in metres; negative when the position is not valid.
  ///   - timestamp: `CLLocation.timestamp`: when iOS measured the position.
  ///   - now: the moment iOS handed it over.
  static func mayBeShared(horizontalAccuracy: Double, timestamp: Date, now: Date) -> Bool {
    guard horizontalAccuracy >= 0, horizontalAccuracy <= maxUncertaintyMeters else {
      return false
    }
    // A time slightly in the future (the clock was set) is not "old".
    return now.timeIntervalSince(timestamp) <= maxAge
  }
}
