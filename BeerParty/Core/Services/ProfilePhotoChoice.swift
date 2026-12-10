import Foundation

/// Words for the photo that was chosen on the profile screen and is not saved
/// yet.
enum ProfilePhotoChoice {
  /// The button that takes the chosen photo away again. With a saved picture
  /// it says what comes back; without one there is nothing to go back to.
  static func removeTitle(hasSavedPhoto: Bool) -> String {
    hasSavedPhoto ? "Keep my current picture" : "Remove this photo"
  }
}
