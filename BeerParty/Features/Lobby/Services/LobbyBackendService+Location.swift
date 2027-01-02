import Foundation
import Supabase

// The lobby's requests about where members are, and the BAC write that
// goes to the same table: this member's sharing settings, sending and
// clearing the own position, reading the lobby's positions, and writing
// the own BAC estimate into `member_state`. Moved here from
// `LobbyBackendService.swift` unchanged (Q20 part 3).
extension LobbyBackendService {
  // Throws when the profile cannot be read. A failure is not "sharing off":
  // the caller decides what a missing answer means (`LocationSettingsLoad`).
  // Asked for as a list, so that "no profile row" is an empty answer and not
  // an error like a lost connection (`LocationSharingRead`).
  func fetchLocationSharingSettings(userID: UUID) async throws -> LocationSharingSettings {
    let rows: [LocationSharingRow] = try await supabase
      .from("profiles")
      .select(LocationSharingRead.columns)
      .eq("id", value: userID)
      .limit(1)
      .execute()
      .value
    return LocationSharingRead.settings(in: rows)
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

  // The positions stored for a lobby, and nothing else: one request. Names
  // and photos come from the roster the screen already holds
  // (`MemberPositions.rows`).
  func fetchMemberPositions(lobbyID: UUID) async throws -> [MemberPosition] {
    let stateRows: [MemberPositionRow] = try await supabase
      .from("member_state")
      .select(MemberPositions.columns)
      .eq("lobby_id", value: lobbyID)
      .execute()
      .value

    return MemberPositions.positions(in: stateRows)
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
}
