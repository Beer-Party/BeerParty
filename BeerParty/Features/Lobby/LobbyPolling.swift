import Foundation

/// What the lobby screen's 30-second timer still has to ask the server for.
/// A lobby opened from "Your Lobbies" days after it closed starts the same
/// timers as a live one, although nothing in it changes any more. No UI, no
/// network.
enum LobbyPolling {
  /// True while drinks, members and locations are still refreshed: the lobby
  /// is open, or it closed less than five hours ago
  /// (`MadeItHomeWindow.liveUpdatesAfterClosing`).
  ///
  /// - Parameter closedAt: when the lobby was closed, if this phone knows it.
  ///   Without it (for example after the 24-hour auto-close, which leaves no
  ///   closing note), a closed lobby counts as closed for good.
  static func liveUpdatesContinue(isLobbyActive: Bool, closedAt: Date?, now: Date) -> Bool {
    if isLobbyActive {
      return true
    }
    guard let closedAt else { return false }
    return now.timeIntervalSince(closedAt) < MadeItHomeWindow.liveUpdatesAfterClosing
  }

  /// True while the timer should go on asking whether the lobby is still open
  /// and what its motions are. That is as long as the live updates run, and
  /// after that only while a motion is still shown as open for voting, so
  /// that it gets its result. Once this is false nothing in the lobby can
  /// change except its deletion, and pull-to-refresh still reloads everything.
  static func shouldPollStatusAndMotions(
    isLobbyActive: Bool,
    closedAt: Date?,
    hasMotionOpenForVoting: Bool,
    now: Date
  ) -> Bool {
    hasMotionOpenForVoting
      || liveUpdatesContinue(isLobbyActive: isLobbyActive, closedAt: closedAt, now: now)
  }
}
