import Foundation

/// What the lobby screen reads of the signed-in user's profile row: the two
/// location sharing switches and nothing else. Weight, age and gender are
/// not needed for that, so they are not asked for.
struct LocationSharingRow: Decodable, Equatable {
  let shareForeground: Bool?
  let shareBackground: Bool?

  enum CodingKeys: String, CodingKey {
    case shareForeground = "share_location_foreground"
    case shareBackground = "share_location_background"
  }
}

/// No UI, no network: `LobbyBackendService` sends the request.
enum LocationSharingRead {
  /// The columns of `profiles` the lobby screen asks for.
  static let columns = "share_location_foreground,share_location_background"

  /// The switches in the answer. No profile row, or a switch that was never
  /// set, is "off": nothing is shared that the user did not switch on.
  static func settings(in rows: [LocationSharingRow]) -> LocationSharingSettings {
    LocationSharingSettings(
      shareForeground: rows.first?.shareForeground ?? false,
      shareBackground: rows.first?.shareBackground ?? false
    )
  }
}
