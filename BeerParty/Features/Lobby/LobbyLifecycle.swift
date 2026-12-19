import Foundation

/// The end of a lobby as the lobby screen holds it: whether "Closing Time",
/// "Leave Lobby" or "Delete Lobby" is on its way, and whether the lobby has
/// vanished under the screen because its host deleted it. No UI, no
/// network: the lobby screen sends the requests and reports back.
struct LobbyLifecycle: Equatable {
  /// True while "Closing Time", "Leave Lobby" or "Delete Lobby" is being
  /// sent: the three buttons are off until the answer is there.
  private(set) var isActionRunning = false
  /// True once this screen has learned that the lobby no longer exists.
  private(set) var isGone = false
  /// The alert that says so (`LobbyOpenState.goneMessage`). The screen
  /// closes when it is confirmed.
  var isShowingGoneAlert = false

  /// False once the lobby is gone: there is nothing left to ask about, so
  /// the 30-second question "is the lobby still open?" stops.
  var asksForStatus: Bool {
    !isGone
  }

  /// "Closing Time", "Leave Lobby" or "Delete Lobby" is being sent.
  mutating func beginAction() {
    isActionRunning = true
  }

  /// The answer is there, whichever it was.
  mutating func finishAction() {
    isActionRunning = false
  }

  /// A request has said that the lobby no longer exists.
  ///
  /// True the first time: the screen then ends quick add and location
  /// sharing, and the alert is shown. False when it is known already
  /// (several requests can say it in the same 30 seconds), and while this
  /// phone is itself closing, leaving or deleting the lobby: that action
  /// closes the screen, and "deleted by its host" would be wrong.
  mutating func lobbyIsGone() -> Bool {
    guard !isGone, !isActionRunning else { return false }
    isGone = true
    isShowingGoneAlert = true
    return true
  }

  // MARK: closing

  static let onlyCreatorClosesMessage = "Only the lobby creator can close the lobby."

  /// The sentence that refuses "Closing Time", or nil when it may be sent.
  /// The button is only shown to the creator; this is the same check once
  /// more, right before the request.
  static func closeRefusal(isCreator: Bool) -> String? {
    isCreator ? nil : onlyCreatorClosesMessage
  }
}
