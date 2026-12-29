import Foundation

// The errors and the plain values the lobby's requests hand to the screen.
// They were the first two hundred lines of `LobbyBackendService.swift`
// (Q20 part 1); nothing in them talks to the network.

enum LobbyJoinError: LocalizedError {
  case noActiveLobbyForInviteCode
  case duplicateInviteCodes
  case inviteCodeUnavailable

  var errorDescription: String? {
    switch self {
    case .noActiveLobbyForInviteCode:
      return "No active lobby found for that invite code."
    case .duplicateInviteCodes:
      return "Multiple lobbies share that invite code. Ask the host to create a new unique code."
    case .inviteCodeUnavailable:
      return "Invite code is unavailable for this lobby."
    }
  }
}

enum LobbyLifecycleError: LocalizedError {
  case lobbyNotFound
  case notCreator
  case lobbyClosed
  case closeDenied

  var errorDescription: String? {
    switch self {
    case .lobbyNotFound:
      return "Lobby not found."
    case .notCreator:
      return "Only the lobby creator can perform this action."
    case .lobbyClosed:
      return "Lobby is closed. Drinks can no longer be added."
    case .closeDenied:
      return "Could not close lobby due to backend permissions."
    }
  }

  /// True when a request found that the lobby row no longer exists, which
  /// means its host deleted the lobby. A failed request (offline, timeout) is
  /// a different error and is not "gone".
  static func meansLobbyIsGone(_ error: Error) -> Bool {
    guard let lifecycleError = error as? LobbyLifecycleError else { return false }
    return lifecycleError == .lobbyNotFound
  }
}

enum DrinkMutationError: LocalizedError {
  case editWindowExpired
  case invalidInput
  case outOfRange

  var errorDescription: String? {
    switch self {
    case .editWindowExpired:
      return "Drinks can only be edited or deleted within 15 minutes of being added."
    case .invalidInput:
      return "Enter a drink name, volume, and ABV before saving."
    case .outOfRange:
      return "\(DrinkInputLimits.volumeMessage) \(DrinkInputLimits.abvMessage)"
    }
  }
}

struct LobbyAnalyticsPayload {
  let currentUserID: UUID
  let members: [LobbyMemberData]
  let drinks: [LobbyDrink]
  let bacParamsByUserId: [UUID: LobbyBACParamsData]
}

struct LobbyRoster {
  let members: [LobbyMemberData]
  let bacParamsByUserId: [UUID: LobbyBACParamsData]

  // True when the member list on screen no longer matches the lobby.
  static func needsReload(shownMemberIDs: [UUID], latestMemberIDs: [UUID]) -> Bool {
    Set(shownMemberIDs) != Set(latestMemberIDs)
  }

  /// True when a member has no BAC values yet. That happens when the list was
  /// read between a new member's `lobby_members` row and their BAC row; without
  /// another read their BAC would use the fallback values all night.
  static func hasMemberWithoutBACValues(
    memberIDs: [UUID],
    paramsByUserId: [UUID: LobbyBACParamsData]
  ) -> Bool {
    memberIDs.contains { paramsByUserId[$0] == nil }
  }

  /// True when a freshly loaded roster differs from the one on screen in
  /// anything that is shown or used: members, nicknames, photos or BAC values.
  /// The order in which the server returns the members does not count.
  static func differs(
    shownMembers: [LobbyMemberData],
    shownParamsByUserId: [UUID: LobbyBACParamsData],
    latest: LobbyRoster
  ) -> Bool {
    sortedByID(shownMembers) != sortedByID(latest.members)
      || shownParamsByUserId != latest.bacParamsByUserId
  }

  private static func sortedByID(_ members: [LobbyMemberData]) -> [LobbyMemberData] {
    members.sorted { $0.userId.uuidString < $1.userId.uuidString }
  }
}

struct LobbyMemberData: Identifiable, Equatable {
  let userId: UUID
  let nickname: String
  let profilePicPath: String?

  var id: UUID { userId }
}

struct MemberLocationData: Identifiable {
  let userId: UUID
  let nickname: String
  let lat: Double
  let lng: Double
  let updatedAt: Date
  let profilePicPath: String?

  var id: UUID { userId }
}

struct LocationSharingSettings: Equatable {
  let shareForeground: Bool
  let shareBackground: Bool
}

struct LobbyDrink: Identifiable, Equatable {
  let id: UUID
  let userId: UUID
  let name: String
  let volumeMl: Double
  let abv: Double
  let consumedAt: Date

  var alcoholGrams: Double {
    volumeMl * (abv / 100) * 0.789
  }
}

struct LobbyBACParamsData: Equatable {
  let userId: UUID
  let tbw: Double
  let eliminationPerHourPromille: Double
}

struct LobbyMeta {
  let lobbyID: UUID
  let createdBy: UUID?
  let createdAt: Date?
  let isActive: Bool
}

struct LobbyMotionVote: Identifiable {
  let motionId: UUID
  let userId: UUID
  let vote: MotionVoteChoice
  let votedAt: Date

  var id: UUID { userId }
}

struct LobbyMotion: Identifiable {
  let id: UUID
  let lobbyId: UUID
  let createdBy: UUID
  let proposerNickname: String
  let targetText: String
  let delayMinutes: Int
  let createdAt: Date
  let targetAt: Date
  let votingClosesAt: Date
  let status: MotionStatus
  let passed: Bool?
  let resolvedAt: Date?
  let notifiedAt: Date?
  let votes: [LobbyMotionVote]

  var ayeCount: Int {
    votes.filter { $0.vote == .aye }.count
  }

  var neighCount: Int {
    votes.filter { $0.vote == .neigh }.count
  }

  var isActive: Bool {
    status == .active
  }
}
