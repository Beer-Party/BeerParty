import Foundation

/// Words for the photo that was chosen on the profile screen and is not saved
/// yet.
enum ProfilePhotoChoice {
  /// The button that takes the chosen photo away again. With a saved picture
  /// it says what comes back; without one there is nothing to go back to.
  static func removeTitle(hasSavedPhoto: Bool) -> String {
    hasSavedPhoto ? "Keep my current picture" : "Remove this photo"
  }

  // MARK: taking the saved picture down (S18)

  /// The line under the avatar that is about the saved picture.
  enum SavedPhotoLine: Equatable {
    /// Nothing to say: no saved picture, or a new one has been chosen (then
    /// `removeTitle` has the line).
    case nothing
    /// "Remove my picture".
    case offerRemoval
    /// The user asked for the removal; "Save Profile" carries it out. Shown
    /// with the way back.
    case removalPending
  }

  static let removeSavedTitle = "Remove my picture"
  static let keepSavedTitle = "Keep my current picture"
  static let removalNote = "Your picture is removed when you tap Save Profile."

  static func savedPhotoLine(
    hasSavedPhoto: Bool,
    hasChosenPhoto: Bool,
    isMarkedForRemoval: Bool
  ) -> SavedPhotoLine {
    guard hasSavedPhoto, !hasChosenPhoto else { return .nothing }
    return isMarkedForRemoval ? .removalPending : .offerRemoval
  }

  /// Whether "Save Profile" takes the saved picture down: the user asked for
  /// it and has not chosen another picture since (a chosen one replaces the
  /// saved one as before).
  static func removesSavedPhoto(
    hasSavedPhoto: Bool,
    hasChosenPhoto: Bool,
    isMarkedForRemoval: Bool
  ) -> Bool {
    savedPhotoLine(
      hasSavedPhoto: hasSavedPhoto,
      hasChosenPhoto: hasChosenPhoto,
      isMarkedForRemoval: isMarkedForRemoval
    ) == .removalPending
  }
}

/// The profile row as "Save Profile" sends it.
///
/// `UserProfile`'s own encoding leaves an empty `profilePicPath` out of the
/// request, and the database then keeps the column as it is. That is right
/// for a save that does not touch the picture, and it is why a save could
/// never take a picture down. With `removesPhoto` the column is sent as an
/// explicit null.
struct ProfileSaveRequest: Encodable {
  let profile: UserProfile
  let removesPhoto: Bool

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: UserProfile.CodingKeys.self)
    try container.encode(profile.id, forKey: .id)
    try container.encode(profile.weight, forKey: .weight)
    try container.encode(profile.age, forKey: .age)
    try container.encode(profile.gender, forKey: .gender)
    if removesPhoto {
      try container.encodeNil(forKey: .profilePicPath)
    } else {
      try container.encodeIfPresent(profile.profilePicPath, forKey: .profilePicPath)
    }
    try container.encode(profile.shareLocationForeground, forKey: .shareLocationForeground)
    try container.encode(profile.shareLocationBackground, forKey: .shareLocationBackground)
  }
}
