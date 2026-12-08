import Foundation

/// The second look that "Closing Time", "Delete Lobby" and "Leave Lobby"
/// ask for: the first tap arms the button (it then reads "Confirm ..."),
/// a second tap within eight seconds carries the action out, and after
/// eight seconds the button is as it was. No UI, no network, no clock: the
/// lobby screen runs the eight seconds and reports back with `expire`.
struct TwoTapConfirmation: Equatable {
  /// How long the second tap may take, in seconds.
  static let window: TimeInterval = 8

  /// What a tap on one of the buttons led to.
  enum Tap: Equatable {
    /// It was the first tap: show `prompt`, and call `expire` with this
    /// `arming` number when the eight seconds are over.
    case armed(prompt: String, arming: Int)
    /// Carry the action out.
    case confirmed
  }

  /// The button whose first tap has been made, if any. Only one at a time:
  /// a first tap on another button takes this one's place.
  private(set) var armed: LobbyActions.Kind?
  /// Counts the first taps, so that eight seconds started by an earlier
  /// one cannot switch a later one off.
  private(set) var arming = 0

  func isArmed(_ kind: LobbyActions.Kind) -> Bool {
    armed == kind
  }

  /// False for "Made it home", which is sent on the first tap.
  static func needsSecondTap(_ kind: LobbyActions.Kind) -> Bool {
    prompt(for: kind) != nil
  }

  /// The line shown after the first tap, or nil for an action that needs no
  /// second one.
  static func prompt(for kind: LobbyActions.Kind) -> String? {
    switch kind {
    case .madeItHome:
      return nil
    case .closingTime:
      return "Tap 'Confirm Closing Time' within 8 seconds to close the lobby."
    case .deleteLobby:
      return "Tap 'Confirm Delete Lobby' within 8 seconds to delete permanently."
    case .leaveLobby:
      return "Leaving removes the drinks you logged in this lobby. Tap 'Confirm Leave Lobby' within 8 seconds to leave."
    }
  }

  /// A tap on the button for `kind`.
  mutating func tap(_ kind: LobbyActions.Kind) -> Tap {
    guard let prompt = Self.prompt(for: kind) else {
      return .confirmed
    }
    if armed == kind {
      armed = nil
      return .confirmed
    }
    armed = kind
    arming += 1
    return .armed(prompt: prompt, arming: arming)
  }

  /// The eight seconds after the first tap numbered `arming` are over.
  /// Does nothing when that tap has been confirmed or replaced since.
  mutating func expire(arming: Int) {
    guard arming == self.arming else { return }
    armed = nil
  }

  /// The action is no longer on offer (the lobby was closed from another
  /// phone while "Confirm Closing Time" was showing). Leaves another armed
  /// button alone.
  mutating func disarm(_ kind: LobbyActions.Kind) {
    if armed == kind {
      armed = nil
    }
  }

  /// Back to "nothing armed", for when the screen goes away.
  mutating func reset() {
    armed = nil
  }
}
