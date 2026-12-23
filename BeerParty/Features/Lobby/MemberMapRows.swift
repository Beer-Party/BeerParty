import CoreLocation
import Foundation

/// The positions the lobby's map draws: what the last refresh brought, which
/// of them are fresh enough to show, and whether the map has been moved to
/// them yet. No UI, no network.
struct MemberMapRows {
  /// A pin is shown while its position is at most this old.
  static let freshFor: TimeInterval = 5 * 60

  /// Every position of the last refresh, old ones included.
  private(set) var rows: [MemberLocationData] = []

  /// True once the map has been moved to the members. It is moved by itself
  /// once per visit; afterwards only the re-centre button moves it, so the
  /// map does not jump away under the user's finger at every refresh.
  private(set) var hasCentred = false

  /// The positions to draw at `now`: those not older than `freshFor`.
  func visible(now: Date) -> [MemberLocationData] {
    let staleCutoff = now.addingTimeInterval(-Self.freshFor)
    return rows.filter { $0.updatedAt >= staleCutoff }
  }

  /// Where the visible pins are, for framing the map.
  func coordinates(now: Date) -> [CLLocationCoordinate2D] {
    visible(now: now).map {
      CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng)
    }
  }

  /// A refresh brought `rows`; they take the place of the old ones.
  mutating func loaded(_ rows: [MemberLocationData]) {
    self.rows = rows
  }

  /// True while the map should still be moved to the members by itself.
  var wantsCentring: Bool { !hasCentred }

  /// The map was moved to the members by itself.
  mutating func centred() {
    hasCentred = true
  }

  /// Takes a member's pin away at once, without waiting for the next
  /// refresh. Nothing happens while the user is not known.
  mutating func remove(userID: UUID?) {
    guard let userID else { return }
    rows.removeAll { $0.userId == userID }
  }
}
