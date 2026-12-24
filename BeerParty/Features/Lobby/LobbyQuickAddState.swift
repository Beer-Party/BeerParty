import Foundation

/// The Lock Screen buttons as the lobby screen holds them: the switch, the
/// "use my drink as the custom button" switch, the custom button itself and
/// the sign-in token the buttons use. No UI, no ActivityKit, no network:
/// the lobby screen asks `LobbyLiveActivityService` and the backend, and
/// reports back.
struct LobbyQuickAddState: Equatable {
  /// The switch "Quick add on the Lock Screen". The switch writes it; this
  /// screen puts it back when the buttons cannot be shown.
  var isEnabled = false
  /// The switch under "Add Drink": a drink added by hand becomes the
  /// custom button.
  var usesManualDrinkAsCustom = true
  /// The custom button, when there is one.
  private(set) var customPreset: QuickAddDrinkPreset?
  /// The access token as last given to the Lock Screen buttons.
  private(set) var accessToken: String?

  // MARK: what was saved on this phone

  /// Takes over what this phone has saved when the lobby is loaded.
  ///
  /// - Parameters:
  ///   - savedPreset: the custom button saved for this lobby.
  ///   - contextLobbyID: the lobby of the saved Lock Screen buttons, nil
  ///     when none are saved.
  ///   - contextPreset: the custom button those buttons carry.
  ///   - lobbyID: the lobby on screen.
  /// - Returns: true when the saved buttons have to be ended: they are
  ///   this lobby's, and it is closed. Buttons of another lobby are left
  ///   alone and the switch is off.
  mutating func restore(
    savedPreset: QuickAddDrinkPreset?,
    contextLobbyID: UUID?,
    contextPreset: QuickAddDrinkPreset?,
    lobbyID: UUID,
    isLobbyActive: Bool
  ) -> Bool {
    if let savedPreset {
      customPreset = savedPreset
    }

    guard let contextLobbyID, contextLobbyID == lobbyID else {
      isEnabled = false
      return false
    }

    guard isLobbyActive else {
      isEnabled = false
      return true
    }

    isEnabled = true
    if customPreset == nil {
      customPreset = contextPreset
    }
    return false
  }

  // MARK: the switch

  /// Why the buttons cannot be shown. The screen puts the switch back and
  /// shows the sentence.
  enum Refusal: Equatable {
    case lobbyClosed
    /// Live Activities are switched off for the app in Settings.
    case activitiesSwitchedOff
    /// No signed-in user or no token to give to the buttons.
    case notSignedIn

    var message: String {
      switch self {
      case .lobbyClosed:
        return "This lobby is closed. Widget quick add is unavailable."
      case .activitiesSwitchedOff:
        return QuickAddWidgetSection.activitiesSwitchedOffMessage
      case .notSignedIn:
        return "Could not activate widget quick add. Please sign in again."
      }
    }
  }

  /// What stands in the way before anything is asked of the backend, or
  /// nil. A closed lobby comes first: there the Settings do not matter.
  static func refusal(isLobbyActive: Bool, activitiesAllowed: Bool) -> Refusal? {
    guard isLobbyActive else { return .lobbyClosed }
    guard activitiesAllowed else { return .activitiesSwitchedOff }
    return nil
  }

  /// True when the session has to be asked for a token before the buttons
  /// can be shown.
  var needsAccessToken: Bool {
    accessToken == nil
  }

  /// `.notSignedIn` when the user or the token is still missing after the
  /// session was asked.
  func signInRefusal(userID: UUID?) -> Refusal? {
    guard userID != nil, accessToken != nil else { return .notSignedIn }
    return nil
  }

  /// The buttons are not shown: the switch goes back to off. The custom
  /// button and the token are kept for the next time.
  mutating func turnOff() {
    isEnabled = false
  }

  // MARK: the token and the custom button

  /// The session's token, as read when the lobby is loaded or the switch is
  /// turned on.
  mutating func setAccessToken(_ token: String) {
    accessToken = token
  }

  /// A token the auth client has issued since. True when it replaced the
  /// one held, so the Lock Screen buttons have to be written again; false
  /// for the same token, an empty one or none (`LockScreenTokenRefresh`).
  mutating func replaceAccessToken(with fresh: String?) -> Bool {
    guard let token = LockScreenTokenRefresh.replacement(stored: accessToken, fresh: fresh) else {
      return false
    }
    accessToken = token
    return true
  }

  /// A drink added by hand becomes the custom button.
  mutating func setCustomPreset(_ preset: QuickAddDrinkPreset) {
    customPreset = preset
  }

  // MARK: writing the buttons

  /// Who the Lock Screen buttons add drinks as.
  struct Credentials: Equatable {
    let userID: UUID
    let accessToken: String
  }

  /// What the buttons are written with, or nil when they are not to be
  /// written: the switch is off, the lobby is closed, or the user or the
  /// token is not known yet.
  func credentials(userID: UUID?, isLobbyActive: Bool) -> Credentials? {
    guard isEnabled, isLobbyActive, let userID, let accessToken else { return nil }
    return Credentials(userID: userID, accessToken: accessToken)
  }

  /// Whether the buttons offer "Aye" and "Neigh": there is an open motion
  /// and this member has not voted on it yet.
  ///
  /// - Parameter voterIDs: who has voted on the open motion; nil when no
  ///   motion is open.
  static func showsMotionVote(voterIDs: [UUID]?, userID: UUID) -> Bool {
    guard let voterIDs else { return false }
    return !voterIDs.contains(userID)
  }
}
