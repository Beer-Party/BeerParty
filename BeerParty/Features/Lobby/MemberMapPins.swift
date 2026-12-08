import Foundation

/// The words on and about a member's pin on the lobby map. No UI, no
/// network: `MemberMapSection` draws what this decides.
enum MemberMapPins {
  /// What stands under the user's own pin instead of their nickname.
  static let ownCaption = "You"

  /// True for the pin of the signed-in user.
  static func isOwn(_ row: MemberLocationData, currentUserID: UUID?) -> Bool {
    guard let currentUserID else { return false }
    return row.userId == currentUserID
  }

  /// The name under a pin: "You" for the user's own, otherwise the nickname.
  static func caption(for row: MemberLocationData, currentUserID: UUID?) -> String {
    isOwn(row, currentUserID: currentUserID) ? ownCaption : row.nickname
  }

  /// What VoiceOver says for a pin: whose it is and how old the position is,
  /// for example "Sam, location from 2 minutes ago".
  static func spokenLabel(for row: MemberLocationData, currentUserID: UUID?, now: Date) -> String {
    let name = caption(for: row, currentUserID: currentUserID)
    return "\(name), location from \(spokenAge(of: row.updatedAt, now: now))"
  }

  /// "just now" for less than a minute (and for a time that lies ahead,
  /// which a phone with a wrong clock can send), then whole minutes.
  static func spokenAge(of updatedAt: Date, now: Date) -> String {
    let minutes = Int(now.timeIntervalSince(updatedAt) / 60)
    if minutes < 1 { return "just now" }
    if minutes == 1 { return "1 minute ago" }
    return "\(minutes) minutes ago"
  }
}
