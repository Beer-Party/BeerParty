import Foundation
import Supabase

// The lobby's requests about its members coming and going: reading the
// invite code, joining, making a lobby (with the clean-up of a half-made
// one), leaving and deleting. Moved here from `LobbyBackendService.swift`
// unchanged (Q20 part 5). Closing a lobby is still in the main file.
extension LobbyBackendService {
  // Loads the invite code for a specific lobby.
  func fetchInviteCode(lobbyID: UUID) async throws -> String {
    let rows: [LobbyInviteCodeRow] = try await supabase
      .from("lobbies")
      .select("invite_code")
      .eq("id", value: lobbyID)
      .limit(1)
      .execute()
      .value

    guard let inviteCode = rows.first?.inviteCode, !inviteCode.isEmpty else {
      throw LobbyJoinError.inviteCodeUnavailable
    }
    return inviteCode
  }

  // Joins the current user to the lobby identified by invite code and initializes member rows.
  func joinLobby(inviteCode: String, nickname: String) async throws -> LobbyDestination {
    try NameLimits.check(nickname, kind: .nickname)

    let session = try await supabase.auth.session
    // Capital and small letters do not matter: "Beer" finds the lobby "beer".
    let lobbyRows: [LobbyJoinRow] = try await supabase
      .from("lobbies")
      .select("id,name,invite_code")
      .ilike("invite_code", pattern: LobbyInvite.caseInsensitivePattern(for: inviteCode))
      .eq("is_active", value: true)
      .limit(20)
      .execute()
      .value

    let lobby: LobbyJoinRow
    switch LobbyInvite.match(typed: inviteCode, among: lobbyRows.map(\.inviteCode)) {
    case .none:
      throw LobbyJoinError.noActiveLobbyForInviteCode
    case .several:
      throw LobbyJoinError.duplicateInviteCodes
    case .one(let index):
      lobby = lobbyRows[index]
    }

    let memberRequest = CreateLobbyMemberRequest(
      lobbyId: lobby.id,
      userId: session.user.id,
      nickname: nickname,
      role: "guest"
    )

    try await supabase
      .from("lobby_members")
      .upsert(memberRequest, onConflict: "lobby_id,user_id")
      .execute()

    let memberStateRequest = UpsertMemberStateRequest(
      lobbyId: lobby.id,
      userId: session.user.id,
      lat: nil,
      lng: nil,
      updatedAt: Date()
    )

    try await supabase
      .from("member_state")
      .upsert(memberStateRequest, onConflict: "lobby_id,user_id")
      .execute()

    try await ensureCurrentUserBACParams(lobbyID: lobby.id, userID: session.user.id)

    return LobbyDestination(lobbyID: lobby.id, lobbyName: lobby.name)
  }

  // Creates a lobby with the current user as its admin member. If a step after
  // the lobby row fails, the lobby row is removed again so the invite code is free.
  func createLobby(name: String, inviteCode: String, nickname: String) async throws -> LobbyDestination {
    try NameLimits.check(name, kind: .lobbyName)
    try NameLimits.check(nickname, kind: .nickname)

    let session = try await supabase.auth.session
    let userID = session.user.id

    var holders = try await lobbiesHolding(inviteCode: inviteCode)
    let ownHolders = holders.filter { $0.createdBy == userID }
    if !ownHolders.isEmpty {
      // A lobby of this user's with no members is what an earlier failed attempt
      // left behind (its clean-up fails too when the connection is gone).
      for holder in ownHolders {
        if try await hasNoMembers(lobbyID: holder.id) {
          await removeHalfMadeLobby(lobbyID: holder.id, creatorID: userID)
        }
      }
      holders = try await lobbiesHolding(inviteCode: inviteCode)
    }
    guard holders.isEmpty else {
      throw LobbyCreationError.inviteCodeInUse
    }

    let created = try await LobbyCreation.perform(
      create: { () async throws -> CreatedLobby in
        let request = CreateLobbyRequest(
          createdBy: userID,
          name: name,
          inviteCode: inviteCode,
          isActive: true
        )
        do {
          let lobby: CreatedLobby = try await supabase
            .from("lobbies")
            .insert(request, returning: .representation)
            .single()
            .execute()
            .value
          return lobby
        } catch where DatabaseError.isUniqueViolation(error) {
          // The check above cannot see every lobby (a closed one of other
          // people, one made in this very second). The database can.
          throw LobbyCreationError.inviteCodeInUse
        }
      },
      finish: { (lobby: CreatedLobby) async throws -> Void in
        let memberRequest = CreateLobbyMemberRequest(
          lobbyId: lobby.id,
          userId: userID,
          nickname: nickname,
          role: "admin"
        )
        try await supabase
          .from("lobby_members")
          .insert(memberRequest)
          .execute()

        let memberStateRequest = UpsertMemberStateRequest(
          lobbyId: lobby.id,
          userId: userID,
          lat: nil,
          lng: nil,
          updatedAt: Date()
        )
        try await supabase
          .from("member_state")
          .upsert(memberStateRequest, onConflict: "lobby_id,user_id")
          .execute()

        try await ensureCurrentUserBACParams(lobbyID: lobby.id, userID: userID)
      },
      undo: { (lobby: CreatedLobby) async -> Void in
        await removeHalfMadeLobby(lobbyID: lobby.id, creatorID: userID)
      }
    )

    return LobbyDestination(lobbyID: created.id, lobbyName: created.name)
  }

  // Open lobbies whose code is the same apart from capital and small letters,
  // so a new lobby cannot take "Beer" while "beer" is in use. A closed lobby
  // no longer holds its code (B38); `joinLobby` looks at open lobbies only too.
  private func lobbiesHolding(inviteCode: String) async throws -> [LobbyCodeHolderRow] {
    let rows: [LobbyCodeHolderRow] = try await supabase
      .from("lobbies")
      .select("id,created_by,invite_code")
      .eq("is_active", value: true)
      .ilike("invite_code", pattern: LobbyInvite.caseInsensitivePattern(for: inviteCode))
      .limit(20)
      .execute()
      .value
    return rows.filter { LobbyInvite.isSameCode($0.inviteCode, inviteCode) }
  }

  private func hasNoMembers(lobbyID: UUID) async throws -> Bool {
    let rows: [LobbyMembershipRow] = try await supabase
      .from("lobby_members")
      .select("lobby_id")
      .eq("lobby_id", value: lobbyID)
      .limit(1)
      .execute()
      .value
    return rows.isEmpty
  }

  // Best effort, in the same order as deleteLobby: the creator's own rows, then
  // the lobby row. Errors are ignored; whatever is left is found on the next try.
  private func removeHalfMadeLobby(lobbyID: UUID, creatorID: UUID) async {
    for table in ["member_state", "lobby_member_bac_params", "lobby_members"] {
      _ = try? await supabase
        .from(table)
        .delete()
        .eq("lobby_id", value: lobbyID)
        .eq("user_id", value: creatorID)
        .execute()
    }

    _ = try? await supabase
      .from("lobbies")
      .delete()
      .eq("id", value: lobbyID)
      .eq("created_by", value: creatorID)
      .execute()
  }

  // Removes the current user from this lobby and deletes their lobby-specific data.
  func leaveLobby(lobbyID: UUID) async throws {
    let session = try await supabase.auth.session
    let userID = session.user.id

    try await supabase
      .from("drinks")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .execute()

    try await supabase
      .from("member_state")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .execute()

    try await supabase
      .from("lobby_member_bac_params")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .execute()

    try await supabase
      .from("lobby_members")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .execute()
  }

  // Deletes the full lobby and all related data. Only the creator can do this.
  func deleteLobby(lobbyID: UUID) async throws {
    let session = try await supabase.auth.session
    let ownerRows: [LobbyMetaRow] = try await supabase
      .from("lobbies")
      .select("id,created_by,created_at,is_active")
      .eq("id", value: lobbyID)
      .eq("created_by", value: session.user.id)
      .limit(1)
      .execute()
      .value

    guard !ownerRows.isEmpty else {
      throw LobbyLifecycleError.notCreator
    }

    try await supabase
      .from("drinks")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .execute()

    try await supabase
      .from("member_state")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .execute()

    try await supabase
      .from("lobby_member_bac_params")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .execute()

    try await supabase
      .from("lobby_members")
      .delete()
      .eq("lobby_id", value: lobbyID)
      .execute()

    try await supabase
      .from("lobbies")
      .delete()
      .eq("id", value: lobbyID)
      .eq("created_by", value: session.user.id)
      .execute()
  }
}

private struct LobbyInviteCodeRow: Decodable {
  let inviteCode: String

  enum CodingKeys: String, CodingKey {
    case inviteCode = "invite_code"
  }
}

private struct LobbyCodeHolderRow: Decodable {
  let id: UUID
  let createdBy: UUID?
  let inviteCode: String

  enum CodingKeys: String, CodingKey {
    case id
    case createdBy = "created_by"
    case inviteCode = "invite_code"
  }
}

private struct LobbyJoinRow: Decodable {
  let id: UUID
  let name: String
  let inviteCode: String

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case inviteCode = "invite_code"
  }
}
