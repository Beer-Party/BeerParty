import XCTest
@testable import BeerParty

@MainActor
final class MemberPositionsTests: XCTestCase {

  private let ada = UUID()
  private let bob = UUID()
  private let stranger = UUID()
  private let time = Date(timeIntervalSince1970: 1_800_000_000)

  private func member(_ userID: UUID, _ nickname: String, photo: String? = nil) -> LobbyMemberData {
    LobbyMemberData(userId: userID, nickname: nickname, profilePicPath: photo)
  }

  private func position(_ userID: UUID, lat: Double = 52.52, lng: Double = 13.405) -> MemberPosition {
    MemberPosition(userId: userID, lat: lat, lng: lng, updatedAt: time)
  }

  // MARK: - What is asked for

  func testAsksForThePositionColumnsOnly() {
    XCTAssertEqual(MemberPositions.columns, "user_id,lat,lng,updated_at")
  }

  // MARK: - Reading the answer

  func testReadsARowWithAPosition() throws {
    let json = """
      [{"user_id":"\(ada.uuidString)","lat":52.5,"lng":13.4,"updated_at":"2027-01-15T08:00:00.123456+00:00"}]
      """
    let rows = try JSONDecoder().decode([MemberPositionRow].self, from: Data(json.utf8))

    let positions = MemberPositions.positions(in: rows)

    XCTAssertEqual(positions.count, 1)
    XCTAssertEqual(positions.first?.userId, ada)
    XCTAssertEqual(positions.first?.lat, 52.5)
    XCTAssertEqual(positions.first?.lng, 13.4)
    XCTAssertEqual(positions.first?.updatedAt, DatabaseTimestamp.date(from: "2027-01-15T08:00:00.123456+00:00"))
    XCTAssertNotNil(positions.first?.updatedAt)
  }

  func testARowWithoutAPositionIsLeftOut() throws {
    let json = """
      [{"user_id":"\(ada.uuidString)","lat":null,"lng":null,"updated_at":"2027-01-15T08:00:00+00:00"},
       {"user_id":"\(bob.uuidString)","lat":52.5,"lng":null,"updated_at":"2027-01-15T08:00:00+00:00"}]
      """
    let rows = try JSONDecoder().decode([MemberPositionRow].self, from: Data(json.utf8))

    XCTAssertTrue(MemberPositions.positions(in: rows).isEmpty)
  }

  func testARowWithAnUnreadableTimeIsLeftOut() {
    let rows = [MemberPositionRow(userId: ada, lat: 52.5, lng: 13.4, updatedAt: "yesterday")]

    XCTAssertTrue(MemberPositions.positions(in: rows).isEmpty)
  }

  // MARK: - Names and photos from the roster

  func testAPositionGetsTheNameAndPhotoOfItsMember() {
    let rows = MemberPositions.rows(
      positions: [position(ada, lat: 48.1, lng: 11.5)],
      members: [member(bob, "Bob"), member(ada, "Ada", photo: "ada/photo.jpg")]
    )

    XCTAssertEqual(rows.count, 1)
    XCTAssertEqual(rows.first?.userId, ada)
    XCTAssertEqual(rows.first?.nickname, "Ada")
    XCTAssertEqual(rows.first?.profilePicPath, "ada/photo.jpg")
    XCTAssertEqual(rows.first?.lat, 48.1)
    XCTAssertEqual(rows.first?.lng, 11.5)
    XCTAssertEqual(rows.first?.updatedAt, time)
  }

  func testAMemberWithoutAPhotoHasNone() {
    let rows = MemberPositions.rows(positions: [position(bob)], members: [member(bob, "Bob")])

    XCTAssertEqual(rows.first?.nickname, "Bob")
    XCTAssertNil(rows.first?.profilePicPath)
  }

  func testAPositionOfSomeoneWhoIsNotAMemberIsLeftOut() {
    let rows = MemberPositions.rows(
      positions: [position(stranger), position(ada)],
      members: [member(ada, "Ada"), member(bob, "Bob")]
    )

    XCTAssertEqual(rows.map(\.userId), [ada])
  }

  func testAMemberWithoutAPositionHasNoRow() {
    let rows = MemberPositions.rows(
      positions: [position(ada)],
      members: [member(ada, "Ada"), member(bob, "Bob")]
    )

    XCTAssertEqual(rows.map(\.nickname), ["Ada"])
  }

  func testKeepsTheOrderOfThePositions() {
    let rows = MemberPositions.rows(
      positions: [position(bob), position(ada)],
      members: [member(ada, "Ada"), member(bob, "Bob")]
    )

    XCTAssertEqual(rows.map(\.nickname), ["Bob", "Ada"])
  }

  func testNoRosterMeansNoPins() {
    XCTAssertTrue(MemberPositions.rows(positions: [position(ada)], members: []).isEmpty)
  }

  func testAMemberListedTwiceDoesNotBreakTheJoin() {
    let rows = MemberPositions.rows(
      positions: [position(ada)],
      members: [member(ada, "Ada"), member(ada, "Ada again")]
    )

    XCTAssertEqual(rows.count, 1)
  }
}
