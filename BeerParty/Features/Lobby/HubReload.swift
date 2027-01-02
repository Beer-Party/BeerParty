import Foundation

/// Whether the hub reads "Your Lobbies" again when the app comes back to
/// the front. The hub loads when it appears and on pull-to-refresh; left
/// open overnight it would otherwise show yesterday's lobby as "ACTIVE"
/// with yesterday's member count (U27). No UI, no network.
enum HubReload {
  /// A look at another app and back within this time changes nothing: no
  /// request for every glance at a message.
  static let minimumAge: TimeInterval = 60

  /// - Parameters:
  ///   - lastLoadedAt: when the hub last started loading, nil if it never
  ///     has.
  ///   - now: the moment the app became active.
  static func isDue(lastLoadedAt: Date?, now: Date) -> Bool {
    guard let lastLoadedAt else { return true }
    let age = now.timeIntervalSince(lastLoadedAt)
    // A load "in the future" means the clock was changed: read again.
    return age < 0 || age >= minimumAge
  }
}
