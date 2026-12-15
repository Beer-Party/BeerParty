import Foundation

/// The profile photos uploaded during one visit to the profile form whose
/// profile write failed afterwards. Saving a profile is two requests: the
/// photo goes into the `profile_pics` bucket under a new name, then the
/// profile row is written with that name. When the second one fails, the
/// file is in the bucket and no profile points at it.
///
/// Two things are done about that. A second tap on "Save" with the same
/// photo uses the file that is already there instead of uploading it again
/// under another name. And once a save works, every file of a failed try
/// that the profile does not point at is deleted.
///
/// A file is deliberately not deleted right after the failed write: a
/// request whose answer got lost on the way may have been saved all the
/// same, and deleting then would leave a profile that points at nothing.
/// No UI, no network.
struct UnsavedPhotoUploads: Equatable {
  /// The files uploaded in a save that then failed, oldest first.
  private(set) var paths: [String] = []
  /// The photo that the newest of them holds.
  private(set) var lastPhoto: Data?

  /// The path to write into the profile when `photo` is the one the last
  /// failed try has already uploaded; nil when it has to be uploaded.
  func pathToReuse(for photo: Data) -> String? {
    guard let lastPhoto, lastPhoto == photo else { return nil }
    return paths.last
  }

  /// The profile write failed after `photo` was put at `path` (uploaded in
  /// this try, or reused from the one before).
  mutating func saveFailed(photo: Data, path: String) {
    guard !path.isEmpty else { return }
    // The same name can come twice: the fallback name `avatar.jpg`, or two
    // tries within one second. It then holds the newer photo.
    paths.removeAll { $0 == path }
    paths.append(path)
    lastPhoto = photo
  }

  /// The files to delete now that the profile has been saved and points at
  /// `saved` (nil for a profile without a photo): every file of a failed
  /// try except the saved one. Only files in the user's own folder are
  /// named, as in `ProfilePhotoPath.replacedPath`.
  func leftovers(saved: String?, userID: UUID) -> [String] {
    let folder = "\(userID.uuidString)/".lowercased()
    return paths.filter { $0 != saved && $0.lowercased().hasPrefix(folder) }
  }
}
