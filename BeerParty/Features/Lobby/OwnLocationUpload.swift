import Foundation

/// Whether this phone may write its position into the lobby right now.
/// No UI, no network.
enum OwnLocationUpload {
  /// - Parameters:
  ///   - sharesLocation: the "Share my location" switch is on.
  ///   - hasEndedSharing: sharing was ended for this visit to the lobby
  ///     screen and the stored position cleared.
  ///   - isPausedAfterHome: "Made it home" was sent with sharing on.
  ///   - continuesLiveUpdates: the lobby is open, or closed for less than
  ///     five hours.
  ///   - isLeavingLobby: "Leave Lobby" is deleting this member's rows. An
  ///     upload is an upsert: one that arrives after the delete would put
  ///     the row back, with a position, into a lobby the user has left.
  static func isAllowed(
    sharesLocation: Bool,
    hasEndedSharing: Bool,
    isPausedAfterHome: Bool,
    continuesLiveUpdates: Bool,
    isLeavingLobby: Bool
  ) -> Bool {
    sharesLocation && !hasEndedSharing && !isPausedAfterHome
      && continuesLiveUpdates && !isLeavingLobby
  }
}
