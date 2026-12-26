import Foundation
import Supabase

// The lobby's requests about motions: proposing one, reading them with
// their votes, voting, asking the database to close what is due, and
// announcing a passed motion once. Moved here from
// `LobbyBackendService.swift` unchanged (Q20 part 2).
extension LobbyBackendService {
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
