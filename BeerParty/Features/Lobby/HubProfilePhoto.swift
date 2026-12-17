import Foundation

/// What the hub reads of the signed-in user's profile row: the path of the
/// photo and nothing else. Weight, age and gender are not needed to show a
/// photo, so they are not asked for, and a row in which one of them is
/// empty still gives its photo.
struct HubProfilePhotoRow: Decodable, Equatable {
  let profilePicPath: String?

  enum CodingKeys: String, CodingKey {
    case profilePicPath = "profile_pic_path"
  }
}

/// No UI, no network: `PreLobbyView` sends the request.
enum HubProfilePhoto {
  /// The columns of `profiles` the hub asks for.
  static let columns = "profile_pic_path"

  /// The photo's path in the answer, or nil when the user has no profile
  /// row or no photo. An empty path is no photo.
  static func path(in rows: [HubProfilePhotoRow]) -> String? {
    guard let path = rows.first?.profilePicPath, !path.isEmpty else { return nil }
    return path
  }
}
