import Foundation

/// The invite code in the header of the lobby screen: fetched when the user
/// asks for it, shown for ten seconds, and kept after that so it can still
/// be shared. No UI, no network, no clock: the lobby screen fetches the
/// code, runs the ten seconds and reports back with `hide`.
struct InviteCodeReveal: Equatable {
  /// How long the code stays on the screen, in seconds.
  static let window: TimeInterval = 10

  /// True while the code is being fetched ("Revealing...").
  private(set) var isFetching = false
  /// The code while it is shown.
  private(set) var shown: String?
  /// The code once it has been fetched. It stays, so that "Share invite
  /// code" is still there when the line with the code has gone again.
  private(set) var shareable: String?
  /// Counts the times the code was shown, so that ten seconds started by
  /// an earlier tap cannot hide the code of a later one too soon.
  private(set) var showing = 0

  /// The user tapped "Reveal invite code".
  mutating func beginFetching() {
    isFetching = true
  }

  /// The code arrived. Call `hide` with the number returned when the ten
  /// seconds are over.
  mutating func show(_ code: String) -> Int {
    isFetching = false
    shown = code
    shareable = code
    showing += 1
    return showing
  }

  /// The code could not be fetched. A code fetched earlier stays as it is.
  mutating func fetchFailed() {
    isFetching = false
  }

  /// The ten seconds after the showing numbered `showing` are over. Does
  /// nothing when the code has been shown again since.
  mutating func hide(showing: Int) {
    guard showing == self.showing else { return }
    shown = nil
  }
}
