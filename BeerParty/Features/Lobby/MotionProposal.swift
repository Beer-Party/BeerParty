import Foundation

/// The form for a new motion in the lobby's "Motions" section: where to go,
/// in how many minutes, and whether it is being sent. No UI, no network:
/// the lobby screen sends the motion and reports back with `created` and
/// `finish`.
struct MotionProposal: Equatable {
  /// What the "In" picker shows before the user has chosen.
  static let defaultDelayMinutes = 15

  /// What a tap on "Create Motion" led to.
  enum Attempt: Equatable {
    /// Not sent; show this line.
    case refused(message: String)
    /// Nothing was typed; do nothing.
    case nothingTyped
    /// Send this motion; call `created` when that worked, and `finish`
    /// when everything that follows the tap is over.
    case send(target: String, delayMinutes: Int, proposerNickname: String)
  }

  /// The destination as typed.
  var targetText = ""
  /// The choice of the "In" picker.
  var delayMinutes = MotionProposal.defaultDelayMinutes
  /// True from a tap that sends until `finish`: the button reads
  /// "Creating..." and is off.
  private(set) var isSending = false

  /// A tap on "Create Motion". The checks and their order are the ones the
  /// lobby screen made before: the lobby is open, no other motion is open
  /// for voting, the user's nickname is known, and something was typed.
  mutating func begin(isLobbyActive: Bool, hasActiveMotion: Bool, nickname: String?) -> Attempt {
    guard isLobbyActive else {
      return .refused(message: "Lobby is closed. Cannot create motions.")
    }
    guard !hasActiveMotion else {
      return .refused(message: "There is already an active motion.")
    }
    guard let nickname else {
      return .refused(message: "Could not determine your nickname.")
    }
    let target = targetText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !target.isEmpty else {
      return .nothingTyped
    }
    isSending = true
    return .send(target: target, delayMinutes: delayMinutes, proposerNickname: nickname)
  }

  /// The motion was created: the field is emptied, the chosen minutes
  /// stay. The button stays off until `finish`, so that a second motion
  /// cannot be sent before the list shows the first.
  mutating func created() {
    targetText = ""
  }

  /// Everything that followed the tap is over, whether it worked or not.
  /// After a failure the words are still in the field for another try.
  mutating func finish() {
    isSending = false
  }
}
