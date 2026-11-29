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
  func testTheBACIsSentUnderTheColumnNameOfTheTable() throws {
    let request = UpsertMemberBACRequest(
      lobbyId: lobbyID,
      userId: userID,
      bacEstimate: 0.042,
      updatedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )
    let object = try json(request)

    XCTAssertEqual(Set(object.keys), ["lobby_id", "user_id", "bac_estimate", "updated_at"])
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
}
