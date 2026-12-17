import Foundation

/// What to do with the Lock Screen buttons (the Live Activity) when a lobby
/// wants them shown, and whether a lobby may take them away. The activity
/// carries the lobby's name and cannot change it, so buttons that were
/// started in another lobby are replaced, not reused, and so are buttons
/// that iOS has ended. No UI, no ActivityKit:
/// `LobbyLiveActivityService` carries the plan out.
struct QuickAddActivityPlan: Equatable {
  /// What iOS says about an activity it lists. The plan's own, so that it
  /// stays free of ActivityKit; `LobbyLiveActivityService` translates.
  enum ListedState: Equatable {
    /// On the Lock Screen and can be brought up to date (iOS: active,
    /// stale or pending).
    case live
    /// Still on the Lock Screen, but over: iOS ends an activity after
    /// eight hours and shows it for up to four more. An update does
    /// nothing to it.
    case ended
    /// Over and no longer on the Lock Screen: swiped away by the user, or
    /// removed by iOS.
    case dismissed
  }

  /// One entry of the activities iOS lists for this app.
  struct Listed: Equatable {
    /// The lobby id as the activity stores it (text).
    let lobbyID: String
    let state: ListedState

    /// An activity that can still be brought up to date.
    static func live(_ lobbyID: String) -> Listed {
      Listed(lobbyID: lobbyID, state: .live)
    }
  }

  /// Positions, in the list of activities that was given, of the ones to
  /// end for good (removed from the Lock Screen at once): every activity
  /// of another lobby, any second one of this lobby, and any of this lobby
  /// that is over.
  let end: [Int]
  /// Position of the activity to bring up to date, or nil when a new one has
  /// to be started.
  let update: Int?

  /// - Parameters:
  ///   - activitiesAllowed: false when Live Activities are switched off for
  ///     the app in Settings.
  ///   - listed: every activity iOS lists for this app, with its state.
  ///   - lobbyID: the lobby that wants its buttons shown.
  /// - Returns: nil when nothing can be shown; then nothing is ended either.
  static func plan(
    activitiesAllowed: Bool,
    listed: [Listed],
    lobbyID: UUID
  ) -> QuickAddActivityPlan? {
    guard activitiesAllowed else { return nil }

    var end: [Int] = []
    var update: Int?
    for (index, activity) in listed.enumerated() {
      // Only a live activity can be brought up to date. One that is over
      // is taken away and, with none live, a new one started: the switch
      // says "on", so the buttons are shown.
      let isReusable = activity.state == .live
        && UUID(uuidString: activity.lobbyID) == lobbyID
      if update == nil, isReusable {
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
