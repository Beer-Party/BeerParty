import XCTest
@testable import BeerParty

@MainActor
final class MemberMapPinsTests: XCTestCase {
  private let me = UUID()
  private let sam = UUID()
  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  private func row(_ userID: UUID, _ nickname: String, secondsAgo: TimeInterval = 0) -> MemberLocationData {
    MemberLocationData(
      userId: userID,
      nickname: nickname,
      lat: 59.91,
      lng: 10.75,
      updatedAt: now.addingTimeInterval(-secondsAgo),
      profilePicPath: nil
    )
  }

  func testTheUsersOwnPinIsCalledYou() {
    XCTAssertTrue(MemberMapPins.isOwn(row(me, "Lev"), currentUserID: me))
    XCTAssertEqual(MemberMapPins.caption(for: row(me, "Lev"), currentUserID: me), "You")
  }

  func testAnotherMembersPinCarriesTheirNickname() {
    XCTAssertFalse(MemberMapPins.isOwn(row(sam, "Sam"), currentUserID: me))
    XCTAssertEqual(MemberMapPins.caption(for: row(sam, "Sam"), currentUserID: me), "Sam")
  }

  func testWithoutAKnownUserEveryPinCarriesItsNickname() {
    XCTAssertFalse(MemberMapPins.isOwn(row(me, "Lev"), currentUserID: nil))
    XCTAssertEqual(MemberMapPins.caption(for: row(me, "Lev"), currentUserID: nil), "Lev")
  }

  func testAgeIsSpokenInWholeMinutes() {
    XCTAssertEqual(MemberMapPins.spokenAge(of: now, now: now), "just now")
    XCTAssertEqual(MemberMapPins.spokenAge(of: now.addingTimeInterval(-59), now: now), "just now")
    XCTAssertEqual(MemberMapPins.spokenAge(of: now.addingTimeInterval(-60), now: now), "1 minute ago")
    XCTAssertEqual(MemberMapPins.spokenAge(of: now.addingTimeInterval(-119), now: now), "1 minute ago")
    XCTAssertEqual(MemberMapPins.spokenAge(of: now.addingTimeInterval(-290), now: now), "4 minutes ago")
  }

  func testAPositionFromAClockThatRunsAheadIsJustNow() {
    XCTAssertEqual(MemberMapPins.spokenAge(of: now.addingTimeInterval(90), now: now), "just now")
  }

  func testVoiceOverHearsWhoseLocationItIsAndHowOld() {
    XCTAssertEqual(
      MemberMapPins.spokenLabel(for: row(sam, "Sam", secondsAgo: 130), currentUserID: me, now: now),
      "Sam, location from 2 minutes ago"
    )
    XCTAssertEqual(
      MemberMapPins.spokenLabel(for: row(me, "Lev"), currentUserID: me, now: now),
      "You, location from just now"
    )
  }
}
