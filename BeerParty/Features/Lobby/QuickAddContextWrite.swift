import Foundation

/// Whether the Lock Screen buttons have to be written again (Q18). The
/// lobby screen asks for them to be brought up to date at every refresh of
/// the motions, every 30 seconds, and nearly always nothing has changed.
/// iOS counts the updates of a Live Activity and may slow them down for an
/// app that sends many; the one update that matters (a new motion's "Aye"
/// and "Neigh") is then the one that waits. No UI, no ActivityKit:
/// `LobbyLiveActivityService` asks and carries it out.
enum QuickAddContextWrite {
  /// How far ahead the activity's stale date is set at every update.
  static let staleDateAhead: TimeInterval = 2 * 60 * 60

  /// An activity whose stale date is nearer than this gets an update
  /// although nothing changed, so that the date never passes while the
  /// lobby screen is open. With two hours ahead that is about once an hour.
  static let renewsWhenStaleDateIsNearerThan: TimeInterval = 60 * 60

  /// True when the saved context already says everything `wanted` says:
  /// the lobby, the user, the sign-in, the custom button and the motion
  /// with "show the vote". The time of writing is not compared.
  ///
  /// The comparison is with what is saved, not with what the app wrote
  /// last: after a vote from the Lock Screen the widget saves "do not show
  /// the vote" itself (`hidingMotionVote`), and the app's next request says
  /// the same, because the vote is in the list by then. So that request is
  /// "the same" and the buttons stay hidden without another write.
  static func saysTheSame(_ saved: LobbyQuickAddContext?, as wanted: LobbyQuickAddContext) -> Bool {
    guard let saved else { return false }
    return saved.lobbyID == wanted.lobbyID
      && saved.lobbyName == wanted.lobbyName
      && saved.userID == wanted.userID
      && saved.accessToken == wanted.accessToken
      && saved.supabaseURL == wanted.supabaseURL
      && saved.supabaseAnonKey == wanted.supabaseAnonKey
      && saved.lastCustomPreset == wanted.lastCustomPreset
      && saved.activeMotionID == wanted.activeMotionID
      && saved.activeMotionTargetText == wanted.activeMotionTargetText
      // Contexts saved by early versions have no value here; that meant "no".
      && (saved.shouldShowMotionVote ?? false) == (wanted.shouldShowMotionVote ?? false)
  }

  /// Whether a running activity of this lobby is sent an update.
  ///
  /// - Parameters:
  ///   - contextChanged: the opposite of `saysTheSame`.
  ///   - staleDate: the running activity's stale date, if it has one.
  static func updatesActivity(contextChanged: Bool, staleDate: Date?, now: Date) -> Bool {
    if contextChanged { return true }
    guard let staleDate else { return true }
    return staleDate.timeIntervalSince(now) < renewsWhenStaleDateIsNearerThan
  }
}
