import XCTest
@testable import BeerParty

@MainActor
final class HubMemberCountsTests: XCTestCase {
  private let open1 = UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001")!
  private let open2 = UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000002")!
  private let past1 = UUID(uuidString: "BBBBBBBB-0000-0000-0000-000000000001")!
  private let past2 = UUID(uuidString: "BBBBBBBB-0000-0000-0000-000000000002")!

  func testOnlyOpenLobbiesAreCounted() {
    let ids = HubMemberCounts.lobbyIDsToCount([
      .init(id: past1, isOpen: false),
      .init(id: open1, isOpen: true),
      .init(id: past2, isOpen: false),
    ])

    XCTAssertEqual(ids, [open1])
  }

  func testSeveralOpenLobbiesKeepTheirOrder() {
    let ids = HubMemberCounts.lobbyIDsToCount([
      .init(id: open2, isOpen: true),
      .init(id: past1, isOpen: false),
      .init(id: open1, isOpen: true),
    ])

    XCTAssertEqual(ids, [open2, open1])
  }

  func testWithOnlyPastLobbiesNothingIsAskedFor() {
    let ids = HubMemberCounts.lobbyIDsToCount([
      .init(id: past1, isOpen: false),
      .init(id: past2, isOpen: false),
    ])

    XCTAssertTrue(ids.isEmpty)
    XCTAssertTrue(HubMemberCounts.lobbyIDsToCount([]).isEmpty)
  }

  func testMemberRowsAreCountedPerLobby() {
    let counts = HubMemberCounts.counts(memberLobbyIDs: [open1, open2, open1, open1])

    XCTAssertEqual(counts, [open1: 3, open2: 1])
  }

  func testNoRowsGiveNoCounts() {
    XCTAssertTrue(HubMemberCounts.counts(memberLobbyIDs: []).isEmpty)
  }

  func testALobbysRowShowsItsCount() {
    XCTAssertEqual(HubMemberCounts.shownCount(of: open1, in: [open1: 4]), 4)
  }

  // The user is a member, so a lobby that was not counted (a past one, or
  // one the answer had no rows for) has one member at least.
  func testALobbyWithoutACountShowsOne() {
    XCTAssertEqual(HubMemberCounts.shownCount(of: past1, in: [open1: 4]), 1)
    XCTAssertEqual(HubMemberCounts.shownCount(of: open1, in: [:]), 1)
    XCTAssertEqual(HubMemberCounts.shownCount(of: open1, in: [open1: 0]), 1)
  }
}
