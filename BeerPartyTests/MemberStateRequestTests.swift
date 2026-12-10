import XCTest
@testable import BeerParty

@MainActor
final class MemberStateRequestTests: XCTestCase {

  private let lobbyID = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
  private let userID = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!

  /// The request as the JSON object that is sent to the database.
  private func json<Request: Encodable>(_ request: Request) throws -> [String: Any] {
    let data = try JSONEncoder().encode(request)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
  }

  // The column in member_state is "bac_estimate" (supabase/schema.sql). A key
  // the table does not have makes the database refuse the whole request.
  //
  // And no "updated_at" (S14): that column is the age of the member's
  // position. A BAC write that renewed it would put an old position back on
  // everyone's map after each drink and keep the database from clearing it.
  func testTheBACIsSentUnderTheColumnNameOfTheTableAndLeavesThePositionAgeAlone() throws {
    let request = UpsertMemberBACRequest(
      lobbyId: lobbyID,
      userId: userID,
      bacEstimate: 0.042
    )
    let object = try json(request)

    XCTAssertEqual(Set(object.keys), ["lobby_id", "user_id", "bac_estimate"])
    XCTAssertNil(object["updated_at"])
    XCTAssertEqual(object["lobby_id"] as? String, lobbyID.uuidString)
    XCTAssertEqual(object["user_id"] as? String, userID.uuidString)
    XCTAssertEqual(try XCTUnwrap(object["bac_estimate"] as? Double), 0.042, accuracy: 0.000_001)
  }

  // The row written when joining or making a lobby carries no BAC and no
  // position: only columns the table has, and nothing that would overwrite a
  // BAC that is already there when a member joins again.
  func testTheFirstMemberStateRowHasNoBACAndNoPosition() throws {
    let request = UpsertMemberStateRequest(
      lobbyId: lobbyID,
      userId: userID,
      lat: nil,
      lng: nil,
      updatedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )
    let object = try json(request)

    XCTAssertEqual(Set(object.keys), ["lobby_id", "user_id", "updated_at"])
  }

  // The position write is the one that says "this position is fresh".
  func testAPositionWriteDoesCarryItsTime() throws {
    let request = UpdateMemberLocationRequest(
      lobbyId: lobbyID,
      userId: userID,
      lat: 52.52,
      lng: 13.40,
      updatedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )
    let object = try json(request)

    XCTAssertEqual(Set(object.keys), ["lobby_id", "user_id", "lat", "lng", "updated_at"])
  }
}
