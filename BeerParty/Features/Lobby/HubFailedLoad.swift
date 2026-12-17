import Foundation

/// What the hub goes on with when it could not ask for the session. Asking
/// means renewing a sign-in that is more than an hour old over the network,
/// and that fails without a connection. It does not mean "signed out":
/// `AuthViewModel` decides that, and shows the login screen when it is so.
/// No UI, no network.
enum HubFailedLoad {
  struct Kept: Equatable {
    /// The user the hub belongs to; "Sign Out" and "Edit Profile" are drawn
    /// while this is known.
    let userID: UUID?
    /// Whether the lobbies, the photo and the address on screen stay.
    let keepsShownData: Bool
  }

  /// - Parameters:
  ///   - shownUserID: the user whose lobbies the hub shows, nil before the
  ///     first load.
  ///   - signedInUserID: the user the app knows as signed in
  ///     (`AuthViewModel.userId`).
  static func kept(shownUserID: UUID?, signedInUserID: UUID?) -> Kept {
    guard let signedInUserID else {
      // Really signed out. The login screen takes over; show nobody's data.
      return Kept(userID: nil, keepsShownData: false)
    }
    // Rows of another account (signed out and in again as someone else)
    // must not stay under this one's name.
    let isSameUser = shownUserID == nil || shownUserID == signedInUserID
    return Kept(userID: signedInUserID, keepsShownData: isSameUser)
  }
}
