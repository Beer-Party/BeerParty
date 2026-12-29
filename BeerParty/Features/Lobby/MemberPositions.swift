import Foundation

/// One row of `member_state` as the map reads it: who, where and since when.
/// `lat` and `lng` are empty for a member who is not sharing.
struct MemberPositionRow: Decodable, Equatable {
  let userId: UUID
  let lat: Double?
  let lng: Double?
  let updatedAt: String

  enum CodingKeys: String, CodingKey {
    case userId = "user_id"
    case lat
    case lng
    case updatedAt = "updated_at"
  }
}

/// A position a member is sharing, before it has a name and a photo.
struct MemberPosition: Equatable {
  let userId: UUID
  let lat: Double
  let lng: Double
  let updatedAt: Date
}

/// Turns the positions the database holds into what the map draws. The map
/// is refreshed every 20 seconds; names and photos are already on the screen
/// (the roster), so only the positions are asked for. No UI, no network.
enum MemberPositions {
  /// The columns of `member_state` the map asks for.
  static let columns = "user_id,lat,lng,updated_at"

  /// The rows that hold a position and a readable time. A member who is not
  /// sharing has a row with empty `lat` and `lng`; it is left out.
  static func positions(in rows: [MemberPositionRow]) -> [MemberPosition] {
    rows.compactMap { row in
      guard let lat = row.lat, let lng = row.lng else { return nil }
      guard let updatedAt = DatabaseTimestamp.date(from: row.updatedAt) else { return nil }
      return MemberPosition(userId: row.userId, lat: lat, lng: lng, updatedAt: updatedAt)
    }
  }

  /// Each position with the name and photo of its member, in the order of
  /// `positions`. A position whose user is not in the roster is left out:
  /// someone who has left the lobby is not drawn, and a member who has just
  /// joined gets a pin when the roster has been read again.
  static func rows(
    positions: [MemberPosition],
    members: [LobbyMemberData]
  ) -> [MemberLocationData] {
    var memberByID: [UUID: LobbyMemberData] = [:]
    for member in members {
      memberByID[member.userId] = member
    }

    return positions.compactMap { position in
      guard let member = memberByID[position.userId] else { return nil }
      return MemberLocationData(
        userId: position.userId,
        nickname: member.nickname,
        lat: position.lat,
        lng: position.lng,
        updatedAt: position.updatedAt,
        profilePicPath: member.profilePicPath
      )
    }
  }
}
