import Foundation

/// The "3 members" under an open lobby in the hub's list. A past lobby
/// shows its date instead, so its members are not asked for: the list of
/// past lobbies only grows, and counting them all meant one row per member
/// of every lobby the user was ever in, at every appearance of the hub.
/// No UI, no network: `PreLobbyView` sends the request.
enum HubMemberCounts {
  /// A lobby of the list, with whether the hub shows it as open
  /// (`LobbyExpiry.isOpen`, so a lobby that ran out after 24 hours is not).
  struct Lobby: Equatable {
    let id: UUID
    let isOpen: Bool
  }

  /// The lobbies whose member rows are asked for: the open ones, in the
  /// order given. Empty means that no request is needed.
  static func lobbyIDsToCount(_ lobbies: [Lobby]) -> [UUID] {
    lobbies.filter(\.isOpen).map(\.id)
  }

  /// Members per lobby.
  ///
  /// - Parameter memberLobbyIDs: the `lobby_id` of every member row in the
  ///   answer, one per member.
  static func counts(memberLobbyIDs: [UUID]) -> [UUID: Int] {
    var counts: [UUID: Int] = [:]
    for lobbyID in memberLobbyIDs {
      counts[lobbyID, default: 0] += 1
    }
    return counts
  }

  /// The number in a lobby's row. The user is a member of every lobby in
  /// the list, so a lobby without rows in the answer has at least that one.
  static func shownCount(of lobbyID: UUID, in counts: [UUID: Int]) -> Int {
    max(counts[lobbyID] ?? 1, 1)
  }
}
