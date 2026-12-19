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

  // MARK: behind the lock screen (Q19)

  /// The things the lobby screen's four timers ask for or write.
  enum Refresh: CaseIterable {
    /// Whether the lobby is still open (every 30 seconds).
    case lobbyStatus
    /// Who is in the lobby (every 30 seconds).
    case memberIDs
    /// The motions and their votes (every 30 seconds).
    case motions
    /// Drinks and lobby events since the last look (every 30 seconds).
    case newDrinks
    /// This phone's position, sent again while it stays in one place
    /// (every 20 seconds, see `LocationResend`).
    case ownPosition
    /// The other members' positions for the map (every 20 seconds).
    case memberPositions
    /// All drinks (every two minutes).
    case allDrinks
    /// Members with their nicknames and BAC values (every two minutes).
    case roster
    /// This member's BAC, written for the lobby (every five minutes).
    case ownBAC
  }

  /// Whether a timer tick may run `refresh`.
  ///
  /// iOS suspends an app in the background and its timers with it, unless
  /// something keeps it running: with "Share my location in background" on,
  /// the location updates do, and every timer goes on firing behind the lock
  /// screen. Nobody is looking at the screen then, so only what the
  /// background needs is asked for: whether the lobby has closed (so that
  /// sharing ends), this phone's own position, and the motions while the
  /// Lock Screen buttons are on, because they show the vote.
  static func mayRun(_ refresh: Refresh, isInBackground: Bool, isQuickAddOn: Bool) -> Bool {
    guard isInBackground else { return true }
    switch refresh {
    case .lobbyStatus, .ownPosition:
      return true
    case .motions:
      return isQuickAddOn
    case .memberIDs, .newDrinks, .memberPositions, .allDrinks, .roster, .ownBAC:
      return false
    }
  }

  /// What is asked for once when the app is looked at again after a tick
  /// was left out, so that the screen is not up to two minutes behind.
  /// The roster covers the member ids; the status and the own position
  /// were never left out.
  static func catchUp(wasQuickAddOn: Bool) -> [Refresh] {
    Refresh.allCases.filter { refresh in
      refresh != .memberIDs
        && !mayRun(refresh, isInBackground: true, isQuickAddOn: wasQuickAddOn)
    }
  }
}
