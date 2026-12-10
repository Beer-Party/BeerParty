//
//  Lobby.swift
//  BeerParty
//
//  Created by Codex on 2/11/26.
//
import Foundation

struct CreateLobbyRequest: Encodable {
  let createdBy: UUID
  let name: String
  let inviteCode: String
  let isActive: Bool

  enum CodingKeys: String, CodingKey {
    case createdBy = "created_by"
    case name
    case inviteCode = "invite_code"
    case isActive = "is_active"
  }
}

struct CreatedLobby: Decodable {
  let id: UUID
  let name: String
}

struct CreateLobbyMemberRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let nickname: String
  let role: String

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case nickname
    case role
  }
}

struct LobbyDestination: Identifiable, Hashable {
  let lobbyID: UUID
  let lobbyName: String

  var id: UUID { lobbyID }
}

struct LobbyMembershipRow: Decodable {
  let lobbyID: UUID

  enum CodingKeys: String, CodingKey {
    case lobbyID = "lobby_id"
  }
}

struct LobbySummary: Decodable {
  let id: UUID
  let name: String
  let isActive: Bool

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case isActive = "is_active"
  }
}

/// The first `member_state` row of a member, written when joining or making a
/// lobby. It carries no BAC: that is written later with `UpsertMemberBACRequest`.
struct UpsertMemberStateRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let lat: Double?
  let lng: Double?
  let updatedAt: Date

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case lat
    case lng
    case updatedAt = "updated_at"
  }
}

struct UpdateMemberLocationRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let lat: Double?
  let lng: Double?
  let updatedAt: Date

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case lat
    case lng
    case updatedAt = "updated_at"
  }
}

/// The member's current BAC for `member_state`. The column is `bac_estimate`
/// (see `supabase/schema.sql`).
///
/// It carries no `updated_at` on purpose. That column is the age of the
/// member's position: the map shows a pin while it is fresh, and the database
/// clears positions by it. Only a write of the position may renew it;
/// otherwise every drink logged would make an old position look new (S14).
struct UpsertMemberBACRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let bacEstimate: Double

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case bacEstimate = "bac_estimate"
  }
}

struct CreateDrinkRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let name: String
  let volumeMl: Double
  let abv: Double
  let consumedAt: Date

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case name
    case volumeMl = "volume_ml"
    case abv
    case consumedAt = "consumed_at"
  }

  // Written out by hand so that the volume and ABV always go to the database
  // in a form the table can hold (`DrinkAmounts`), whoever built the request.
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(lobbyId, forKey: .lobbyId)
    try container.encode(userId, forKey: .userId)
    try container.encode(name, forKey: .name)
    if let wholeMl = DrinkAmounts.wholeMillilitres(volumeMl) {
      try container.encode(wholeMl, forKey: .volumeMl)
    } else {
      try container.encode(volumeMl, forKey: .volumeMl)
    }
    try container.encode(DrinkAmounts.storedAbv(abv), forKey: .abv)
    try container.encode(consumedAt, forKey: .consumedAt)
  }
}

struct UpdateDrinkRequest: Encodable {
  let name: String
  let volumeMl: Double
  let abv: Double

  enum CodingKeys: String, CodingKey {
    case name
    case volumeMl = "volume_ml"
    case abv
  }

  // As in `CreateDrinkRequest`: whole millilitres, ABV at most 99.99.
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(name, forKey: .name)
    if let wholeMl = DrinkAmounts.wholeMillilitres(volumeMl) {
      try container.encode(wholeMl, forKey: .volumeMl)
    } else {
      try container.encode(volumeMl, forKey: .volumeMl)
    }
    try container.encode(DrinkAmounts.storedAbv(abv), forKey: .abv)
  }
}

struct UpsertLobbyBACParamsRequest: Encodable {
  let lobbyId: UUID
  let userId: UUID
  let tbw: Double
  let elimRate: Double
  let updatedAt: Date

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case tbw
    case elimRate = "elim_rate"
    case updatedAt = "updated_at"
  }
}

enum MotionVoteChoice: String, Codable, CaseIterable {
  case aye
  case neigh
}

enum MotionStatus: String, Codable {
  case active
  case closed
}

struct CreateMotionRequest: Encodable {
  let lobbyId: UUID
  let createdBy: UUID
  let proposerNickname: String
  let targetText: String
  let delayMinutes: Int
  let targetAt: Date
  let votingClosesAt: Date

  enum CodingKeys: String, CodingKey {
    case lobbyId = "lobby_id"
    case createdBy = "created_by"
    case proposerNickname = "proposer_nickname"
    case targetText = "target_text"
    case delayMinutes = "delay_minutes"
    case targetAt = "target_at"
    case votingClosesAt = "voting_closes_at"
  }
}

struct CreateMotionVoteRequest: Encodable {
  let motionId: UUID
  let lobbyId: UUID
  let userId: UUID
  let vote: MotionVoteChoice
  let votedAt: Date

  enum CodingKeys: String, CodingKey {
    case motionId = "motion_id"
    case lobbyId = "lobby_id"
    case userId = "user_id"
    case vote
    case votedAt = "voted_at"
  }
}

struct MotionNotifiedUpdateRequest: Encodable {
  let notifiedAt: Date

  enum CodingKeys: String, CodingKey {
    case notifiedAt = "notified_at"
  }
}
