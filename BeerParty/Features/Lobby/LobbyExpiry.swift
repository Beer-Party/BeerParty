import Foundation

/// A lobby runs out 24 hours after it was made. Nobody taps "Closing Time"
/// for that, so no closing note is written, and only the host's phone may
/// mark the lobby as closed in the database. Every phone therefore has to
/// work out the same thing by itself: whether the lobby still counts as
/// open, and when it closed. No UI, no network.
enum LobbyExpiry {
  /// How long a lobby stays open when nobody closes it.
  static let lifetime: TimeInterval = 24 * 60 * 60

  /// The moment the lobby runs out. nil when its creation time is not known.
  static func runsOutAt(createdAt: Date?) -> Date? {
    createdAt?.addingTimeInterval(lifetime)
  }

  /// True from 24 hours after the lobby was made. A lobby whose creation
  /// time is not known never runs out here; the database's word counts then.
  static func hasRunOut(createdAt: Date?, now: Date) -> Bool {
    guard let end = runsOutAt(createdAt: createdAt) else { return false }
    return now >= end
  }

  /// Whether the lobby counts as open: the database says so and it has not
  /// run out. On a guest's phone the database can go on saying "open" long
  /// after the 24 hours, until the host's phone has marked it.
  static func isOpen(isActiveInDatabase: Bool, createdAt: Date?, now: Date) -> Bool {
    isActiveInDatabase && !hasRunOut(createdAt: createdAt, now: now)
  }

  /// When the lobby closed, as well as this phone can know.
  ///
  /// - Parameters:
  ///   - note: the time of the closing note ("Closing Time" writes one), if
  ///     there is one. It always wins.
  ///   - isOpen: whether the lobby counts as open (`isOpen` above).
  /// - Returns: the note's time; without a note, the moment a closed lobby
  ///   ran out; nil for an open lobby, and for a closed one of which
  ///   neither is known (it then counts as closed for good).
  static func closedAt(note: Date?, isOpen: Bool, createdAt: Date?, now: Date) -> Date? {
    if let note {
      return note
    }
    guard !isOpen, hasRunOut(createdAt: createdAt, now: now) else { return nil }
    return runsOutAt(createdAt: createdAt)
  }
}
