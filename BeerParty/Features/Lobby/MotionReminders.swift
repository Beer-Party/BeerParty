import Foundation

/// A notification this phone plans for the time of a motion that passed:
/// "Motion time: Head towards ...", shown by iOS also when the phone is in a
/// pocket.
struct MotionReminder: Equatable {
  /// The name the notification is planned under: one per motion, so a
  /// motion is planned once.
  let identifier: String
  let fireAt: Date
  /// The lobby's name.
  let title: String
  /// The sentence the lobby screen's banner says at that time.
  let body: String
}

/// Decides which "Motion time" notifications to plan and which to take
/// back, from the motions as last read and the ones already planned. The
/// lobby screen says "Motion time" in its banner, which only reaches a
/// phone that has the lobby open at that moment; a planned notification
/// reaches every phone that saw the result before the time. No UI, no
/// network, no notification centre: `MotionReminderService` does what is
/// decided here.
enum MotionReminders {
  /// Every notification planned here has a name that starts like this.
  static let identifierPrefix = "motion-time."

  /// A notification is only planned for a time at least this far ahead.
  /// Less than that and the lobby screen, which is open right now, says it
  /// itself.
  static let shortestLead: TimeInterval = 5

  /// The start of the names of all notifications of one lobby.
  static func lobbyPrefix(lobbyID: UUID) -> String {
    "\(identifierPrefix)\(lobbyID.uuidString.lowercased())."
  }

  static func identifier(lobbyID: UUID, motionID: UUID) -> String {
    "\(lobbyPrefix(lobbyID: lobbyID))\(motionID.uuidString.lowercased())"
  }

  /// What to do after the motions were read.
  struct Plan: Equatable {
    /// To plan now; none of them is planned yet.
    var toPlan: [MotionReminder] = []
    /// Names of planned notifications that are no longer wanted.
    var toCancel: [String] = []

    var isEmpty: Bool { toPlan.isEmpty && toCancel.isEmpty }
  }

  /// - Parameters:
  ///   - motions: the lobby's motions as last read.
  ///   - isLobbyActive: false once the lobby is closed; nothing is planned
  ///     for a closed lobby and what was planned is taken back.
  ///   - plannedIdentifiers: the names of all notifications the phone has
  ///     waiting, of this lobby or not, of this kind or not.
  static func plan(
    motions: [LobbyMotion],
    lobbyID: UUID,
    lobbyName: String,
    isLobbyActive: Bool,
    plannedIdentifiers: [String],
    now: Date
  ) -> Plan {
    let wanted = isLobbyActive
      ? reminders(for: motions, lobbyID: lobbyID, lobbyName: lobbyName, now: now)
      : []
    let wantedIdentifiers = Set(wanted.map(\.identifier))
    let planned = Set(plannedIdentifiers)
    let ownPlanned = identifiers(ofLobby: lobbyID, in: plannedIdentifiers)

    return Plan(
      toPlan: wanted.filter { !planned.contains($0.identifier) },
      toCancel: ownPlanned.filter { !wantedIdentifiers.contains($0) }
    )
  }

  /// One reminder for each decided motion that passed and whose time is
  /// still ahead. A motion that is still open for voting, one that failed
  /// and one whose time has come have none.
  static func reminders(
    for motions: [LobbyMotion],
    lobbyID: UUID,
    lobbyName: String,
    now: Date
  ) -> [MotionReminder] {
    let earliest = now.addingTimeInterval(shortestLead)
    return motions.compactMap { motion in
      guard !motion.isActive, motion.passed == true, motion.targetAt >= earliest else {
        return nil
      }
      return MotionReminder(
        identifier: identifier(lobbyID: lobbyID, motionID: motion.id),
        fireAt: motion.targetAt,
        title: title(lobbyName: lobbyName),
        body: LobbyAnnouncement.motionDue(target: motion.targetText).message
      )
    }
  }

  /// The lobby's name, or the app's when the lobby has none.
  static func title(lobbyName: String) -> String {
    let name = lobbyName.trimmingCharacters(in: .whitespacesAndNewlines)
    return name.isEmpty ? "BeerParty" : name
  }

  /// The names among `identifiers` that belong to this lobby's motions:
  /// taken back when the lobby is closed, left or deleted.
  static func identifiers(ofLobby lobbyID: UUID, in identifiers: [String]) -> [String] {
    let prefix = lobbyPrefix(lobbyID: lobbyID)
    return identifiers.filter { $0.hasPrefix(prefix) }
  }

  /// The names among `identifiers` that belong to any lobby's motions:
  /// taken back when the user signs out.
  static func allIdentifiers(in identifiers: [String]) -> [String] {
    identifiers.filter { $0.hasPrefix(identifierPrefix) }
  }
}
