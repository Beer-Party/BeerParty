import Foundation

/// How far the profile form has come in fetching the saved profile.
enum ProfileFormLoad: Equatable {
  case loading
  case loaded
  case failed
}

/// Whether the profile form may be saved. Saving writes every field of the
/// form over the saved profile: weight, age, gender, the photo and both
/// location switches. On "Edit Profile" a form that was never filled from the
/// server is empty, so saving it would take the photo away and switch
/// location sharing off without a word. No UI, no network.
enum ProfileFormSave {
  /// Shown on "Edit Profile" when the saved profile could not be fetched.
  static let loadFailedMessage =
    "Couldn't load your profile, so it can't be changed right now. "
    + "Check your connection and try again."

  /// First-time setup has nothing saved to lose and may always save. Editing
  /// may save only a form that was filled from the saved profile.
  static func maySave(isEditingExisting: Bool, load: ProfileFormLoad) -> Bool {
    guard isEditingExisting else { return true }
    return load == .loaded
  }

  /// "Try again" is offered where a failed load stands in the way of saving.
  static func offersRetry(isEditingExisting: Bool, load: ProfileFormLoad) -> Bool {
    isEditingExisting && load == .failed
  }
}
