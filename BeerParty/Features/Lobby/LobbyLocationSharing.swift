import Foundation

/// This member's location sharing as the lobby screen holds it: the two
/// switches, whether they show what is saved, and what has happened to the
/// sharing during this visit to the screen (ended, paused after "Made it
/// home", stopped while leaving). No UI, no network, no CoreLocation: the
/// lobby screen starts and stops the tracking, sends the requests and
/// reports back.
struct LobbyLocationSharing: Equatable {
  /// What to do with the tracking so that it matches the switches.
  enum TrackingStep: Equatable {
    /// "Leave Lobby" is running: stop the updates and write nothing, not
    /// even the clearing of the position (the row is being deleted).
    case stopWithoutClearing
    /// The lobby's live updates are over, or "Made it home" paused the
    /// sharing: stop the updates and clear the stored position (once).
    case endSharing
    /// Sharing is on: start the updates.
    case start(allowsBackground: Bool)
    /// The switch is off: stop the updates and clear the stored position.
    case stopAndClear
  }

  /// "Share my location in foreground".
  var sharesInForeground = false
  /// "Share my location in background".
  var sharesInBackground = false
  /// True once the two switches above show what is saved: read from the
  /// profile, or set by hand on this screen. Until then they are a guess.
  private(set) var hasSettings = false
  /// Sharing was ended for this visit and the stored position cleared (or
  /// the clearing is on its way).
  private(set) var hasEndedSharing = false
  /// True from the tap on "Leave Lobby" until leaving has failed. Nothing is
  /// written into this member's `member_state` row in that time (S16).
  private(set) var isLeavingLobby = false
  /// "Made it home" was sent with sharing on: no position is uploaded for the
  /// rest of this visit to the lobby screen, unless the user switches sharing
  /// off and on again. The saved profile setting is not changed.
  private(set) var isPausedAfterHome = false
  /// When a position was last saved on the server.
  private(set) var lastUploadAt: Date?
  /// The first upload after sharing was switched on by hand may say that it
  /// failed; later ones do not.
  private(set) var reportsNextFailure = false

  // MARK: The switches

  /// The settings were read from the profile.
  mutating func use(_ settings: LocationSharingSettings) {
    sharesInForeground = settings.shareForeground
    sharesInBackground = settings.shareBackground
    hasSettings = true
  }

  /// The foreground switch changed. Switching it by hand is the way to
  /// share again after "Made it home".
  mutating func foregroundSwitchChanged() {
    isPausedAfterHome = false
  }

  /// Background sharing needs foreground sharing: with the first switch off
  /// the second goes off too. Called before the switches are saved.
  mutating func alignBackgroundSwitch() {
    if !sharesInForeground {
      sharesInBackground = false
    }
  }

  /// What is saved for the background switch.
  var backgroundToSave: Bool {
    sharesInForeground && sharesInBackground
  }

  /// The switches were saved to the profile: what they show is known now,
  /// whatever the load said, and the next upload is the user's own.
  mutating func preferenceSaved() {
    hasSettings = true
    reportsNextFailure = sharesInForeground
  }

  /// The toggle still says "on" (it shows the saved setting) while nothing
  /// is shared since "Made it home".
  var showsPausedHint: Bool {
    MadeItHomeSharing.showsPausedHint(
      wantsSharing: sharesInForeground,
      pausedAfterHome: isPausedAfterHome
    )
  }

  // MARK: Tracking

  /// - Parameter continuesLiveUpdates: the lobby is open, or closed for
  ///   less than five hours.
  func trackingStep(continuesLiveUpdates: Bool) -> TrackingStep {
    // A load that ends while "Leave Lobby" is running must not start
    // tracking again.
    if isLeavingLobby {
      return .stopWithoutClearing
    }
    // The second is also reached by pull-to-refresh, which must not start
    // sharing again after "Made it home".
    if !continuesLiveUpdates || isPausedAfterHome {
      return .endSharing
    }
    return sharesInForeground
      ? .start(allowsBackground: sharesInBackground)
      : .stopAndClear
  }

  /// Tracking was started: a later end of sharing clears the position again.
  mutating func trackingStarted() {
    hasEndedSharing = false
  }

  /// Sharing ends (the screen goes away, the lobby's five-hour tail is over,
  /// "Made it home"). True when the stored position has to be cleared now;
  /// false when that was done, or is on its way, already.
  mutating func beginEndingSharing() -> Bool {
    guard !hasEndedSharing else { return false }
    hasEndedSharing = true
    return true
  }

  /// The clearing failed: the next call of `beginEndingSharing` tries again.
  mutating func endingSharingFailed() {
    hasEndedSharing = false
  }

  // MARK: Uploads

  /// Whether this phone may write its position into the lobby right now.
  func mayUpload(continuesLiveUpdates: Bool) -> Bool {
    OwnLocationUpload.isAllowed(
      sharesLocation: sharesInForeground,
      hasEndedSharing: hasEndedSharing,
      isPausedAfterHome: isPausedAfterHome,
      continuesLiveUpdates: continuesLiveUpdates,
      isLeavingLobby: isLeavingLobby
    )
  }

  /// An upload begins. Says whether a failure of it is worth a line: only
  /// the first upload after sharing was switched on reports it, so this
  /// also uses that one chance up.
  mutating func beginUpload(isResend: Bool) -> LobbyWriteOrigin {
    let origin = LobbyWriteOrigin.ofLocationUpload(
      sharingJustSwitchedOn: reportsNextFailure,
      isResend: isResend
    )
    reportsNextFailure = false
    return origin
  }

  /// A position was saved on the server at `time`.
  mutating func uploaded(at time: Date) {
    lastUploadAt = time
  }

  // MARK: "Made it home" and "Leave Lobby"

  /// "Made it home" was sent. True when sharing was on and is paused from
  /// now: the caller then ends the sharing. False when there was nothing to
  /// end (sharing off, or paused already).
  mutating func madeItHome() -> Bool {
    let endsSharing = MadeItHomeSharing.endsSharing(
      wantsSharing: sharesInForeground,
      pausedAfterHome: isPausedAfterHome
    )
    if endsSharing {
      isPausedAfterHome = true
    }
    return endsSharing
  }

  /// The tap on "Leave Lobby": no position is written from here on.
  mutating func beginLeaving() {
    isLeavingLobby = true
  }

  /// Leaving failed. Still a member: share again as the switches say.
  mutating func leavingFailed() {
    isLeavingLobby = false
  }
}
