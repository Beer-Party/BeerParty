import XCTest
@testable import BeerParty

final class LobbyAnnouncementWordsTests: XCTestCase {
  func testALobbyClosingSaysHowLongUpdatesGoOn() {
    XCTAssertEqual(
      LobbyAnnouncement.lobbyClosed(at: Date(timeIntervalSince1970: 0)).message,
      "Lobby closed. Live BAC and location updates end in 5 hours."
    )
  }

  func testTheClosingTimeIsNotPartOfTheWords() {
    XCTAssertEqual(
      LobbyAnnouncement.lobbyClosed(at: Date(timeIntervalSince1970: 0)).message,
      LobbyAnnouncement.lobbyClosed(at: Date(timeIntervalSince1970: 3_600)).message
    )
  }

  func testADueMotionNamesItsDestination() {
    XCTAssertEqual(
      LobbyAnnouncement.motionDue(target: "Irish Pub").message,
      "Motion time: Head towards Irish Pub."
    )
  }

  func testGettingHomeNamesTheMember() {
    XCTAssertEqual(
      LobbyAnnouncement.madeItHome(nickname: "Anna").message,
      "Anna is safely at the fortress of dreams."
    )
  }

  // The sender's own line starts with the sentence the other phones show.
  func testTheSenderOfMadeItHomeReadsTheSameSentence() {
    let others = LobbyAnnouncement.madeItHome(nickname: "Lev").message
    XCTAssertEqual(MadeItHomeSharing.confirmation(nickname: "Lev", endedSharing: false), others)
    XCTAssertEqual(
      MadeItHomeSharing.confirmation(nickname: "Lev", endedSharing: true),
      "\(others) Your location is no longer shared."
    )
  }

  // What the feed decides to announce, in the words of the banner.
  func testTheFeedsFallbacksReadAsSentences() {
    let stranger = UUID()
    let home = LobbyNotice(
      kind: .madeItHome, userId: stranger, motionId: nil, at: Date(timeIntervalSince1970: 10),
      nickname: nil, targetText: nil, drinkRowId: nil, eventId: UUID()
    )
    let due = LobbyNotice(
      kind: .motionDue, userId: stranger, motionId: UUID(), at: Date(timeIntervalSince1970: 20),
      nickname: nil, targetText: nil, drinkRowId: nil, eventId: UUID()
    )

    XCTAssertEqual(
      LobbyEventFeed.announcement(for: [home], nickname: { _ in nil }, motionTarget: { _ in nil })?.message,
      "Member is safely at the fortress of dreams."
    )
    XCTAssertEqual(
      LobbyEventFeed.announcement(for: [due], nickname: { _ in nil }, motionTarget: { _ in nil })?.message,
      "Motion time: Head towards the destination."
    )
  }
}
