import Foundation

/// This member's own BAC as last written to the server, and whether the
/// next write is due. The lobby screen works the value out every 30 seconds
/// for the list; the server only needs it when it has moved. No UI, no
/// network: the lobby screen sends the request and reports back.
struct BACUpload {
  /// A timed write waits this long after the last one that worked.
  static let minimumInterval: TimeInterval = 240
  /// A timed write is left out while the value has moved by less than this.
  static let smallestChange = 0.005

  /// When the last write that worked was made, and with which value. Both
  /// nil until the first one.
  private(set) var lastAt: Date?
  private(set) var lastValue: Double?

  /// Asked first, before the value is worked out: true when a write could be
  /// due at `time`. A forced write (after the user's own action: a drink
  /// added, changed or deleted, the lobby opened or refreshed) always is.
  func mayBeDue(at time: Date, forced: Bool) -> Bool {
    if forced { return true }
    guard let lastAt else { return true }
    return time.timeIntervalSince(lastAt) >= Self.minimumInterval
  }

  /// Asked second, with the value: true when it is worth a write. A forced
  /// write always is, the first one too.
  func isWorthSending(_ bac: Double, forced: Bool) -> Bool {
    if forced { return true }
    guard let lastValue else { return true }
    return abs(lastValue - bac) >= Self.smallestChange
  }

  /// The write worked. A write that failed is not reported, so the next
  /// timer tries again.
  mutating func sent(_ bac: Double, at time: Date) {
    lastAt = time
    lastValue = bac
  }
}
