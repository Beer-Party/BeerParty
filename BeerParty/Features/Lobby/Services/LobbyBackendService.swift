//
//  LobbyBackendService.swift
//  BeerParty
//
//  Created by Codex on 2/14/26.
//
import Foundation
import Supabase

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

struct LobbyBackendService {
  static let madeItHomeDrinkPrefix = "__home__:"
  static let lobbyClosedDrinkPrefix = "__closed__:"
  static let motionArrivedDrinkPrefix = "__motion_due__:"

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

  // Loads lobby metadata and auto-closes it if it has been active for over 24 hours.
  func fetchLobbyMetaAndApplyExpiry(lobbyID: UUID) async throws -> LobbyMeta {
    let rows: [LobbyMetaRow] = try await supabase
      .from("lobbies")
      .select("id,created_by,created_at,is_active")
      .eq("id", value: lobbyID)
      .limit(1)
      .execute()
      .value

    guard var row = rows.first else {
      throw LobbyLifecycleError.lobbyNotFound
    }

    let createdAt = row.createdAt.flatMap(parsePostgresTimestamp)
    if row.isActive, LobbyExpiry.hasRunOut(createdAt: createdAt, now: Date()) {
      // Only the host's phone may write this; on a guest's phone the write
      // changes nothing and the lobby counts as closed here all the same.
      let update = LobbyActiveUpdateRequest(isActive: false)
      try? await supabase
        .from("lobbies")
        .update(update)
        .eq("id", value: lobbyID)
        .execute()
      row.isActive = false
    }

    return LobbyMeta(
      lobbyID: row.id,
      createdBy: row.createdBy,
      createdAt: createdAt,
      isActive: row.isActive
    )
  }

  // Closes the lobby by setting is_active=false. Only the creator can do this.
  func closeLobby(lobbyID: UUID, closingBy nickname: String?) async throws {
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

    let update = LobbyActiveUpdateRequest(isActive: false)
    let updatedRows: [LobbyMetaRow] = try await supabase
      .from("lobbies")
      .update(update, returning: .representation)
      .eq("id", value: lobbyID)
      .eq("created_by", value: session.user.id)
      .execute()
      .value

    guard !updatedRows.isEmpty else {
      throw LobbyLifecycleError.closeDenied
    }

    // Best-effort marker used for in-lobby "closed" event propagation; must not block closure.
    let timestamp = Date()
    let closer = (nickname ?? "Host").trimmingCharacters(in: .whitespacesAndNewlines)
    let payloadName = "\(Self.lobbyClosedDrinkPrefix)\(Self.iso8601WithFractionalSeconds.string(from: timestamp))|\(closer.isEmpty ? "Host" : closer)"
    let marker = CreateDrinkRequest(
      lobbyId: lobbyID,
      userId: session.user.id,
      name: payloadName,
      volumeMl: 0,
      abv: 0,
      consumedAt: timestamp
    )
    try? await supabase
      .from("drinks")
      .insert(marker)
      .execute()
    await recordLobbyEvent(.lobbyClosed(lobbyID: lobbyID))
  }

  // Also writes the event to `lobby_events`, the table that takes over from the
  // prefixed rows in `drinks` (backlog B5). Nothing reads it yet, so this is
  // best effort and never fails the action: the table refuses what its rules
  // do not allow (a second "closed" for a lobby, a second "due" for a motion,
  // "made it home" when this phone's view of the lobby is out of date), and
  // the prefixed row has already been written.
  private func recordLobbyEvent(_ event: LobbyEventRequest) async {
    _ = try? await supabase
      .from("lobby_events")
      .insert(event)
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

  // Ensures the signed-in user has a BAC-parameter row for this lobby.
  func ensureBACParamsForCurrentUser(lobbyID: UUID) async throws {
    let session = try await supabase.auth.session
    try await ensureCurrentUserBACParams(lobbyID: lobbyID, userID: session.user.id)
  }

  // Creates a new drink row for the current user in the target lobby.
  // `consumedAt` is for a drink that is logged late; nil means now.
  func insertDrink(
    lobbyID: UUID,
    consumedAt: Date? = nil,
    name: String,
    volumeMl: Double,
    abv: Double
  ) async throws -> LobbyDrink {
    try NameLimits.check(name, kind: .drinkName)
    guard DrinkInputLimits.allows(volumeMl: volumeMl, abv: abv) else {
      throw DrinkMutationError.outOfRange
    }

    let meta = try await fetchLobbyMetaAndApplyExpiry(lobbyID: lobbyID)
    guard meta.isActive else {
      throw LobbyLifecycleError.lobbyClosed
    }

    let session = try await supabase.auth.session
    let request = CreateDrinkRequest(
      lobbyId: lobbyID,
      userId: session.user.id,
      name: name,
      volumeMl: volumeMl,
      abv: abv,
      consumedAt: DrinkTime.resolved(requested: consumedAt, now: Date(), lobbyCreatedAt: meta.createdAt)
    )

    let insertedRows: [DrinkRow] = try await supabase
      .from("drinks")
      .insert(request)
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .execute()
      .value

    return insertedRows.first.flatMap(drink(from:)) ?? LobbyDrink(
      id: UUID(),
      userId: session.user.id,
      name: name,
      volumeMl: volumeMl,
      abv: abv,
      consumedAt: request.consumedAt
    )
  }

  func updateDrink(
    lobbyID: UUID,
    drinkID: UUID,
    name: String,
    volumeMl: Double,
    abv: Double
  ) async throws -> LobbyDrink {
    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmedName.isEmpty, volumeMl > 0, abv >= 0 else {
      throw DrinkMutationError.invalidInput
    }
    try NameLimits.check(trimmedName, kind: .drinkName)
    guard DrinkInputLimits.allows(volumeMl: volumeMl, abv: abv) else {
      throw DrinkMutationError.outOfRange
    }

    let meta = try await fetchLobbyMetaAndApplyExpiry(lobbyID: lobbyID)
    guard meta.isActive else {
      throw LobbyLifecycleError.lobbyClosed
    }

    let session = try await supabase.auth.session
    let cutoff = Date().addingTimeInterval(-15 * 60)
    let request = UpdateDrinkRequest(
      name: trimmedName,
      volumeMl: volumeMl,
      abv: abv
    )

    let updatedRows: [DrinkRow] = try await supabase
      .from("drinks")
      .update(request)
      .eq("id", value: drinkID)
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: session.user.id)
      .gte("consumed_at", value: Self.iso8601WithFractionalSeconds.string(from: cutoff))
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .execute()
      .value

    guard let updatedDrink = updatedRows.first.flatMap(drink(from:)) else {
      throw DrinkMutationError.editWindowExpired
    }

    return updatedDrink
  }

  func deleteDrink(lobbyID: UUID, drinkID: UUID) async throws {
    let meta = try await fetchLobbyMetaAndApplyExpiry(lobbyID: lobbyID)
    guard meta.isActive else {
      throw LobbyLifecycleError.lobbyClosed
    }

    let session = try await supabase.auth.session
    let cutoff = Date().addingTimeInterval(-15 * 60)
    let deletedRows: [DrinkRow] = try await supabase
      .from("drinks")
      .delete()
      .eq("id", value: drinkID)
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: session.user.id)
      .gte("consumed_at", value: Self.iso8601WithFractionalSeconds.string(from: cutoff))
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .execute()
      .value

    guard !deletedRows.isEmpty else {
      throw DrinkMutationError.editWindowExpired
    }
  }

  // Writes a "made it home" event as a zero-alcohol marker that all lobby members can receive.
  // Also allowed for 5 hours after closing time (`MadeItHomeWindow`); `closedAt`
  // is when the lobby closed, as far as the lobby screen knows.
  func sendMadeItHome(lobbyID: UUID, nickname: String, closedAt: Date?) async throws {
    let meta = try await fetchLobbyMetaAndApplyExpiry(lobbyID: lobbyID)
    guard MadeItHomeWindow.canSend(isLobbyActive: meta.isActive, closedAt: closedAt, now: Date()) else {
      throw LobbyLifecycleError.lobbyClosed
    }

    let session = try await supabase.auth.session
    let safeNickname = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    let payloadNickname = safeNickname.isEmpty ? "Member" : safeNickname
    let request = CreateDrinkRequest(
      lobbyId: lobbyID,
      userId: session.user.id,
      name: "\(Self.madeItHomeDrinkPrefix)\(payloadNickname)",
      volumeMl: 0,
      abv: 0,
      consumedAt: Date()
    )

    try await supabase
      .from("drinks")
      .insert(request)
      .execute()
    await recordLobbyEvent(.madeItHome(lobbyID: lobbyID))
  }

  func createMotion(
    lobbyID: UUID,
    targetText: String,
    delayMinutes: Int,
    proposerNickname: String
  ) async throws -> LobbyMotion {
    try NameLimits.check(targetText, kind: .motionDestination)

    let meta = try await fetchLobbyMetaAndApplyExpiry(lobbyID: lobbyID)
    guard meta.isActive else {
      throw LobbyLifecycleError.lobbyClosed
    }

    let session = try await supabase.auth.session
    let now = Date()
    let cleanTarget = targetText.trimmingCharacters(in: .whitespacesAndNewlines)
    let cleanNickname = proposerNickname.trimmingCharacters(in: .whitespacesAndNewlines)
    let targetAt = now.addingTimeInterval(TimeInterval(delayMinutes * 60))
    let request = CreateMotionRequest(
      lobbyId: lobbyID,
      createdBy: session.user.id,
      proposerNickname: cleanNickname.isEmpty ? "Member" : cleanNickname,
      targetText: cleanTarget,
      delayMinutes: delayMinutes,
      targetAt: targetAt,
      votingClosesAt: MotionTally.votingClosesAt(createdAt: now, targetAt: targetAt)
    )

    let rows: [LobbyMotionRow] = try await supabase
      .from("motions")
      .insert(request)
      .select("id,lobby_id,created_by,proposer_nickname,target_text,delay_minutes,created_at,target_at,voting_closes_at,status,passed,resolved_at,notified_at")
      .limit(1)
      .execute()
      .value

    guard let row = rows.first,
          let motion = motionFromRow(row, votesByMotionID: [:]) else {
      throw LobbyLifecycleError.lobbyNotFound
    }
    return motion
  }

  func fetchMotions(lobbyID: UUID) async throws -> [LobbyMotion] {
    let motionRows: [LobbyMotionRow] = try await supabase
      .from("motions")
      .select("id,lobby_id,created_by,proposer_nickname,target_text,delay_minutes,created_at,target_at,voting_closes_at,status,passed,resolved_at,notified_at")
      .eq("lobby_id", value: lobbyID)
      .order("created_at", ascending: false)
      .execute()
      .value

    let voteRows: [LobbyMotionVoteRow] = try await supabase
      .from("motion_votes")
      .select("motion_id,user_id,vote,voted_at")
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    let votesByMotionID = Dictionary(grouping: voteRows) { $0.motionId }
    return motionRows.compactMap { motionFromRow($0, votesByMotionID: votesByMotionID) }
  }

  func castMotionVote(
    lobbyID: UUID,
    motionID: UUID,
    vote: MotionVoteChoice
  ) async throws {
    let session = try await supabase.auth.session
    let request = CreateMotionVoteRequest(
      motionId: motionID,
      lobbyId: lobbyID,
      userId: session.user.id,
      vote: vote,
      votedAt: Date()
    )

    try await supabase
      .from("motion_votes")
      .upsert(request, onConflict: "motion_id,user_id")
      .execute()
  }

  /// Asks the database to decide the motions of this lobby whose voting time
  /// is over (`close_expired_motions`). The database counts the votes and the
  /// members itself and writes the result; the app no longer writes `status`
  /// or `passed`. Returns how many motions were closed by this call.
  func closeExpiredMotions(lobbyID: UUID) async throws -> Int {
    let closedCount: Int = try await supabase
      .rpc(MotionServerClosing.functionName, params: ["p_lobby_id": lobbyID.uuidString])
      .execute()
      .value
    return closedCount
  }

  // Marks the motion as notified once and writes a broadcast marker for lobby members.
  func notifyMotionArrivalIfNeeded(lobbyID: UUID, motionID: UUID, targetText: String) async throws -> Bool {
    let session = try await supabase.auth.session
    let existingRows: [LobbyMotionRow] = try await supabase
      .from("motions")
      .select("id,lobby_id,created_by,proposer_nickname,target_text,delay_minutes,created_at,target_at,voting_closes_at,status,passed,resolved_at,notified_at")
      .eq("id", value: motionID)
      .eq("lobby_id", value: lobbyID)
      .limit(1)
      .execute()
      .value
    guard let existing = existingRows.first,
          existing.passed == true,
          existing.notifiedAt == nil else {
      return false
    }

    let notifyRequest = MotionNotifiedUpdateRequest(notifiedAt: Date())

    // "Still empty" is asked again in the write itself: of two phones that
    // both read "not announced yet" in the same second, the database lets
    // one through, and the other gets no row back and adds no note (B41).
    let updatedRows: [MotionNotificationRow] = try await supabase
      .from("motions")
      .update(notifyRequest, returning: .representation)
      .eq("id", value: motionID)
      .eq("lobby_id", value: lobbyID)
      .eq("passed", value: true)
      .is("notified_at", value: nil)
      .select("id")
      .execute()
      .value

    guard !updatedRows.isEmpty else { return false }

    let compactTarget = targetText
      .replacingOccurrences(of: "|", with: "/")
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let payload = compactTarget.isEmpty ? "the destination" : compactTarget
    let marker = CreateDrinkRequest(
      lobbyId: lobbyID,
      userId: session.user.id,
      name: "\(Self.motionArrivedDrinkPrefix)\(motionID.uuidString)|\(payload)",
      volumeMl: 0,
      abv: 0,
      consumedAt: Date()
    )
    try? await supabase
      .from("drinks")
      .insert(marker)
      .execute()
    await recordLobbyEvent(.motionDue(lobbyID: lobbyID, motionID: motionID))

    return true
  }

  // Fetches members, drinks, and BAC parameters needed by the lobby BAC UI.
  func fetchLobbyAnalytics(lobbyID: UUID) async throws -> LobbyAnalyticsPayload {
    let session = try await supabase.auth.session
    try? await ensureCurrentUserBACParams(lobbyID: lobbyID, userID: session.user.id)

    let roster = try await fetchLobbyRoster(lobbyID: lobbyID)

    let drinkRows: [DrinkRow] = try await supabase
      .from("drinks")
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .eq("lobby_id", value: lobbyID)
      .order("consumed_at", ascending: true)
      .execute()
      .value

    let drinks = drinkRows.compactMap { row -> LobbyDrink? in
      drink(from: row)
    }

    return LobbyAnalyticsPayload(
      currentUserID: session.user.id,
      members: roster.members,
      drinks: drinks,
      bacParamsByUserId: roster.bacParamsByUserId
    )
  }

  // Loads the lobby's members and their BAC parameters, without drinks.
  func fetchLobbyRoster(lobbyID: UUID) async throws -> LobbyRoster {
    let memberRows: [LobbyMemberRow] = try await supabase
      .from("lobby_members")
      .select("user_id,nickname")
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    let memberIDs = memberRows.map(\.userId)

    let profilePicByUserID = await fetchProfilePicPaths(userIDs: memberIDs)

    let members = memberRows.map {
      let cleanedNickname = ($0.nickname ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
      return LobbyMemberData(
        userId: $0.userId,
        nickname: cleanedNickname.isEmpty ? "Member" : cleanedNickname,
        profilePicPath: profilePicByUserID[$0.userId]
      )
    }

    var bacParamsByUserId: [UUID: LobbyBACParamsData] = [:]
    do {
      let bacParamsRows: [LobbyBACParamsRow] = try await supabase
        .from("lobby_member_bac_params")
        .select("user_id,tbw,elim_rate")
        .eq("lobby_id", value: lobbyID)
        .execute()
        .value

      for row in bacParamsRows {
        guard let tbw = row.tbw, let elimRate = row.elimRate else { continue }
        bacParamsByUserId[row.userId] = LobbyBACParamsData(
          userId: row.userId,
          tbw: tbw,
          eliminationPerHourPromille: elimRate
        )
      }
    } catch {
      // Allow tracker to continue with fallback parameters if this table/policy is not ready yet.
    }

    return LobbyRoster(members: members, bacParamsByUserId: bacParamsByUserId)
  }

  // One cheap request for the live refresh to notice members joining or leaving.
  func fetchLobbyMemberIDs(lobbyID: UUID) async throws -> [UUID] {
    let memberRows: [LobbyMemberRow] = try await supabase
      .from("lobby_members")
      .select("user_id,nickname")
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    return memberRows.map(\.userId)
  }

  // Throws when the profile cannot be read. A failure is not "sharing off":
  // the caller decides what a missing answer means (`LocationSettingsLoad`).
  func fetchLocationSharingSettings(userID: UUID) async throws -> LocationSharingSettings {
    let profile: UserProfile = try await supabase
      .from("profiles")
      .select("id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background")
      .eq("id", value: userID)
      .single()
      .execute()
      .value
    return LocationSharingSettings(
      shareForeground: profile.shareLocationForeground,
      shareBackground: profile.shareLocationBackground
    )
  }

  func upsertMemberLocation(
    lobbyID: UUID,
    userID: UUID,
    lat: Double,
    lng: Double,
    timestamp: Date
  ) async throws {
    let request = UpdateMemberLocationRequest(
      lobbyId: lobbyID,
      userId: userID,
      lat: lat,
      lng: lng,
      updatedAt: timestamp
    )

    try await supabase
      .from("member_state")
      .upsert(request, onConflict: "lobby_id,user_id")
      .execute()
  }

  // Removes the stored coordinates for one member. This is an UPDATE rather than an
  // upsert so that a row deleted by leaving the lobby is not created again.
  func clearMemberLocation(
    lobbyID: UUID,
    userID: UUID,
    timestamp: Date = Date()
  ) async throws {
    try await supabase
      .from("member_state")
      .update(Self.clearedLocationValues(at: timestamp), returning: .minimal)
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .execute()
  }

  // lat and lng have to be sent as explicit JSON nulls. An Encodable struct with
  // optional properties leaves nil values out of the request body, and a column
  // that is left out keeps its old value.
  static func clearedLocationValues(at timestamp: Date) -> [String: AnyJSON] {
    [
      "lat": .null,
      "lng": .null,
      "updated_at": .string(iso8601WithFractionalSeconds.string(from: timestamp))
    ]
  }

  func fetchMemberLocations(lobbyID: UUID) async throws -> [MemberLocationData] {
    let memberRows: [LobbyMemberRow] = try await supabase
      .from("lobby_members")
      .select("user_id,nickname")
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    let stateRows: [MemberStateLocationRow] = try await supabase
      .from("member_state")
      .select("user_id,lat,lng,updated_at")
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    let profilePicByUserID = await fetchProfilePicPaths(userIDs: memberRows.map(\.userId))

    let nicknameByUserID = Dictionary(
      uniqueKeysWithValues: memberRows.map { row in
        let cleanedNickname = (row.nickname ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return (row.userId, cleanedNickname.isEmpty ? "Member" : cleanedNickname)
      }
    )

    return stateRows.compactMap { row in
      guard let lat = row.lat, let lng = row.lng else { return nil }
      guard let updatedAt = parsePostgresTimestamp(row.updatedAt) else { return nil }
      let nickname = nicknameByUserID[row.userId] ?? "Member"
      return MemberLocationData(
        userId: row.userId,
        nickname: nickname,
        lat: lat,
        lng: lng,
        updatedAt: updatedAt,
        profilePicPath: profilePicByUserID[row.userId]
      )
    }
  }

  // Avatar paths for a set of users in one request (it used to be one request per
  // member). A failed request means no avatars, as before; the lobby still loads.
  private func fetchProfilePicPaths(userIDs: [UUID]) async -> [UUID: String] {
    guard !userIDs.isEmpty else { return [:] }
    let rows: [ProfilePhotoRow]? = try? await supabase
      .from("profiles")
      .select("id,profile_pic_path")
      .in("id", values: userIDs)
      .execute()
      .value
    return ProfilePhotoRow.pathsByUserID(rows ?? [])
  }

  // Fetches only drinks newer than the provided timestamp for cheap live updates.
  func fetchNewDrinks(
    lobbyID: UUID,
    after timestamp: Date
  ) async throws -> [LobbyDrink] {
    let rows: [DrinkRow] = try await supabase
      .from("drinks")
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .eq("lobby_id", value: lobbyID)
      .gt("consumed_at", value: Self.iso8601WithFractionalSeconds.string(from: timestamp))
      .order("consumed_at", ascending: true)
      .execute()
      .value

    return rows.compactMap { row in
      drink(from: row)
    }
  }

  // Fetches every drink row of the lobby (system-event rows included), oldest
  // first. Used by the slow full reload that picks up edits and deletions.
  func fetchAllDrinks(lobbyID: UUID) async throws -> [LobbyDrink] {
    let rows: [DrinkRow] = try await supabase
      .from("drinks")
      .select("id,user_id,name,volume_ml,abv,consumed_at")
      .eq("lobby_id", value: lobbyID)
      .order("consumed_at", ascending: true)
      .execute()
      .value

    return rows.compactMap { row in
      drink(from: row)
    }
  }

  // Writes the user's latest BAC estimate into member_state. The row's
  // updated_at is left alone: it is the age of the position (S14).
  func upsertMemberBAC(
    lobbyID: UUID,
    userID: UUID,
    bac: Double
  ) async throws {
    let request = UpsertMemberBACRequest(
      lobbyId: lobbyID,
      userId: userID,
      bacEstimate: bac
    )

    try await supabase
      .from("member_state")
      .upsert(request, onConflict: "lobby_id,user_id")
      .execute()
  }

  // Parses timestamptz strings from Postgres into Date values.
  private func parsePostgresTimestamp(_ raw: String) -> Date? {
    DatabaseTimestamp.date(from: raw)
  }

  private func motionFromRow(
    _ row: LobbyMotionRow,
    votesByMotionID: [UUID: [LobbyMotionVoteRow]]
  ) -> LobbyMotion? {
    guard let createdAt = parsePostgresTimestamp(row.createdAt),
          let targetAt = parsePostgresTimestamp(row.targetAt),
          let votingClosesAt = parsePostgresTimestamp(row.votingClosesAt) else {
      return nil
    }

    let voteRows = votesByMotionID[row.id] ?? []
    let votes: [LobbyMotionVote] = voteRows.compactMap { voteRow in
      guard let votedAt = parsePostgresTimestamp(voteRow.votedAt),
            let vote = MotionVoteChoice(rawValue: voteRow.vote.lowercased()) else {
        return nil
      }
      return LobbyMotionVote(
        motionId: voteRow.motionId,
        userId: voteRow.userId,
        vote: vote,
        votedAt: votedAt
      )
    }

    return LobbyMotion(
      id: row.id,
      lobbyId: row.lobbyId,
      createdBy: row.createdBy,
      proposerNickname: row.proposerNickname,
      targetText: row.targetText,
      delayMinutes: row.delayMinutes,
      createdAt: createdAt,
      targetAt: targetAt,
      votingClosesAt: votingClosesAt,
      status: MotionStatus(rawValue: row.status.lowercased()) ?? .active,
      passed: row.passed,
      resolvedAt: row.resolvedAt.flatMap(parsePostgresTimestamp),
      notifiedAt: row.notifiedAt.flatMap(parsePostgresTimestamp),
      votes: votes.sorted { $0.votedAt < $1.votedAt }
    )
  }

  // Saves the current user's BAC parameters for this lobby, worked out from the
  // profile. A row that is already there is rewritten when it differs (the
  // fallback saved by older versions, or a weight changed since), so the values
  // also count in lobbies joined earlier.
  private func ensureCurrentUserBACParams(lobbyID: UUID, userID: UUID) async throws {
    let existing: [LobbyBACParamsRow] = try await supabase
      .from("lobby_member_bac_params")
      .select("user_id,tbw,elim_rate")
      .eq("lobby_id", value: lobbyID)
      .eq("user_id", value: userID)
      .limit(1)
      .execute()
      .value

    let derived: LobbyBACParamsData
    do {
      let profile: BACProfileFields = try await supabase
        .from("profiles")
        .select("id,weight,age,gender")
        .eq("id", value: userID)
        .single()
        .execute()
        .value
      derived = BACBodyParameters.derive(from: profile)
    } catch {
      // The profile could not be read. Keep a row that is already saved; only a
      // member with no row at all gets the fallback, and the next successful
      // read replaces it.
      if !existing.isEmpty {
        return
      }
      derived = BACBodyParameters.fallback(userID: userID)
    }

    if let saved = existing.first,
       !BACBodyParameters.needsSaving(
         savedTBW: saved.tbw,
         savedEliminationPerHourPromille: saved.elimRate,
         derived: derived
       ) {
      return
    }

    let request = UpsertLobbyBACParamsRequest(
      lobbyId: lobbyID,
      userId: userID,
      tbw: derived.tbw,
      elimRate: derived.eliminationPerHourPromille,
      updatedAt: Date()
    )

    if existing.isEmpty {
      try await supabase
        .from("lobby_member_bac_params")
        .upsert(request, onConflict: "lobby_id,user_id")
        .execute()
    } else {
      // Correcting a row that is already there is best effort: joining or
      // opening a lobby must not fail because of it.
      _ = try? await supabase
        .from("lobby_member_bac_params")
        .upsert(request, onConflict: "lobby_id,user_id")
        .execute()
    }
  }

  private static let iso8601WithFractionalSeconds: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()

  private func drink(from row: DrinkRow) -> LobbyDrink? {
    guard let consumedAt = parsePostgresTimestamp(row.consumedAt) else { return nil }
    return LobbyDrink(
      id: row.id,
      userId: row.userId,
      name: row.name,
      volumeMl: row.volumeMl,
      abv: row.abv,
      consumedAt: consumedAt
    )
  }
}

private struct LobbyMemberRow: Decodable {
  let userId: UUID
  let nickname: String?

  enum CodingKeys: String, CodingKey {
    case userId = "user_id"
    case nickname
  }
}

struct ProfilePhotoRow: Decodable {
  let id: UUID
  let profilePicPath: String?

  enum CodingKeys: String, CodingKey {
    case id
    case profilePicPath = "profile_pic_path"
  }

  // Users without a picture get no entry.
  static func pathsByUserID(_ rows: [ProfilePhotoRow]) -> [UUID: String] {
    var paths: [UUID: String] = [:]
    for row in rows {
      if let path = row.profilePicPath {
        paths[row.id] = path
      }
    }
    return paths
  }
}

private struct MemberStateLocationRow: Decodable {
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

private struct DrinkRow: Decodable {
  let id: UUID
  let userId: UUID
  let name: String
  let volumeMl: Double
  let abv: Double
  let consumedAt: String

  enum CodingKeys: String, CodingKey {
    case id
    case userId = "user_id"
    case name
    case volumeMl = "volume_ml"
    case abv
    case consumedAt = "consumed_at"
  }
}

private struct LobbyBACParamsRow: Decodable {
  let userId: UUID
  let tbw: Double?
  let elimRate: Double?

  enum CodingKeys: String, CodingKey {
    case userId = "user_id"
    case tbw
    case elimRate = "elim_rate"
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

private struct LobbyMetaRow: Decodable {
  let id: UUID
  let createdBy: UUID?
  let createdAt: String?
  var isActive: Bool

  enum CodingKeys: String, CodingKey {
    case id
    case createdBy = "created_by"
    case createdAt = "created_at"
    case isActive = "is_active"
  }
}

private struct LobbyMotionRow: Decodable {
  let id: UUID
  let lobbyId: UUID
  let createdBy: UUID
  let proposerNickname: String
  let targetText: String
  let delayMinutes: Int
  let createdAt: String
  let targetAt: String
  let votingClosesAt: String
  let status: String
  let passed: Bool?
  let resolvedAt: String?
  let notifiedAt: String?

  enum CodingKeys: String, CodingKey {
    case id
    case lobbyId = "lobby_id"
    case createdBy = "created_by"
    case proposerNickname = "proposer_nickname"
    case targetText = "target_text"
    case delayMinutes = "delay_minutes"
    case createdAt = "created_at"
    case targetAt = "target_at"
    case votingClosesAt = "voting_closes_at"
    case status
    case passed
    case resolvedAt = "resolved_at"
    case notifiedAt = "notified_at"
  }
}

private struct LobbyMotionVoteRow: Decodable {
  let motionId: UUID
  let userId: UUID
  let vote: String
  let votedAt: String

  enum CodingKeys: String, CodingKey {
    case motionId = "motion_id"
    case userId = "user_id"
    case vote
    case votedAt = "voted_at"
  }
}

private struct MotionNotificationRow: Decodable {
  let id: UUID
}

private struct LobbyActiveUpdateRequest: Encodable {
  let isActive: Bool

  enum CodingKeys: String, CodingKey {
    case isActive = "is_active"
  }
}
