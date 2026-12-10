import Foundation

/// What to do with the Lock Screen buttons (the Live Activity) when a lobby
/// wants them shown, and whether a lobby may take them away. The activity
/// carries the lobby's name and cannot change it, so buttons that were
/// started in another lobby are replaced, not reused. No UI, no ActivityKit:
/// `LobbyLiveActivityService` carries the plan out.
struct QuickAddActivityPlan: Equatable {
  /// Positions, in the list of running activities that was given, of the
  /// ones to end: every activity of another lobby, and any second one of
  /// this lobby.
  let end: [Int]
  /// Position of the activity to bring up to date, or nil when a new one has
  /// to be started.
  let update: Int?

  /// - Parameters:
  ///   - activitiesAllowed: false when Live Activities are switched off for
  ///     the app in Settings.
  ///   - runningLobbyIDs: the lobby id of each running activity, as the
  ///     activity stores it (text).
  ///   - lobbyID: the lobby that wants its buttons shown.
  /// - Returns: nil when nothing can be shown; then nothing is ended either.
  static func plan(
    activitiesAllowed: Bool,
    runningLobbyIDs: [String],
    lobbyID: UUID
  ) -> QuickAddActivityPlan? {
    guard activitiesAllowed else { return nil }

    var end: [Int] = []
    var update: Int?
    for (index, runningID) in runningLobbyIDs.enumerated() {
      if update == nil, UUID(uuidString: runningID) == lobbyID {
        update = index
      } else {
        end.append(index)
      }
    }
    return QuickAddActivityPlan(end: end, update: update)
  }

  /// Whether a lobby that is closing, being left or deleted may take the
  /// Lock Screen buttons away: only when they are its own. Buttons without
  /// a saved lobby cannot add a drink anywhere, so they may go too.
  ///
  /// - Parameter savedLobbyID: the lobby in the saved quick-add context, if
  ///   there is one.
  static func mayEnd(savedLobbyID: UUID?, onBehalfOf lobbyID: UUID) -> Bool {
    guard let savedLobbyID else { return true }
    return savedLobbyID == lobbyID
  }
}
