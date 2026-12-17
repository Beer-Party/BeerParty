import XCTest
@testable import BeerParty

@MainActor
final class MotionProposalTests: XCTestCase {

  private func form(_ text: String, delay: Int = MotionProposal.defaultDelayMinutes) -> MotionProposal {
    var proposal = MotionProposal()
    proposal.targetText = text
    proposal.delayMinutes = delay
    return proposal
  }

  func testTheFormStartsEmptyWithFifteenMinutes() {
    let proposal = MotionProposal()
    XCTAssertEqual(proposal.targetText, "")
    XCTAssertEqual(proposal.delayMinutes, 15)
    XCTAssertFalse(proposal.isSending)
  }

  func testATypedDestinationIsSentTrimmed() {
    var proposal = form("  The Anchor \n", delay: 30)

    let attempt = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: "Sam")

    XCTAssertEqual(attempt, .send(target: "The Anchor", delayMinutes: 30, proposerNickname: "Sam"))
    XCTAssertTrue(proposal.isSending)
    // The field keeps its words while the request runs.
    XCTAssertEqual(proposal.targetText, "  The Anchor \n")
  }

  func testAClosedLobbyRefuses() {
    var proposal = form("The Anchor")

    let attempt = proposal.begin(isLobbyActive: false, hasActiveMotion: false, nickname: "Sam")

    XCTAssertEqual(attempt, .refused(message: "Lobby is closed. Cannot create motions."))
    XCTAssertFalse(proposal.isSending)
  }

  func testAnotherOpenMotionRefuses() {
    var proposal = form("The Anchor")

    let attempt = proposal.begin(isLobbyActive: true, hasActiveMotion: true, nickname: "Sam")

    XCTAssertEqual(attempt, .refused(message: "There is already an active motion."))
    XCTAssertFalse(proposal.isSending)
  }

  func testAnUnknownNicknameRefuses() {
    var proposal = form("The Anchor")

    let attempt = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: nil)

    XCTAssertEqual(attempt, .refused(message: "Could not determine your nickname."))
    XCTAssertFalse(proposal.isSending)
  }

  // The closed lobby is named first, as before, whatever else is wrong.
  func testTheClosedLobbyIsSaidBeforeTheOtherReasons() {
    var proposal = form("")

    let attempt = proposal.begin(isLobbyActive: false, hasActiveMotion: true, nickname: nil)

    XCTAssertEqual(attempt, .refused(message: "Lobby is closed. Cannot create motions."))
  }

  func testOnlySpacesAreNothingTyped() {
    var proposal = form("   \n ")

    let attempt = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: "Sam")

    XCTAssertEqual(attempt, .nothingTyped)
    XCTAssertFalse(proposal.isSending)
  }

  func testACreatedMotionEmptiesTheFieldAndKeepsTheMinutes() {
    var proposal = form("The Anchor", delay: 30)
    _ = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: "Sam")

    proposal.created()

    XCTAssertEqual(proposal.targetText, "")
    XCTAssertEqual(proposal.delayMinutes, 30)
    // The button stays off while the list of motions is read again.
    XCTAssertTrue(proposal.isSending)

    proposal.finish()

    XCTAssertFalse(proposal.isSending)
    XCTAssertEqual(proposal.targetText, "")
  }

  func testAFailedRequestKeepsTheWordsForAnotherTry() {
    var proposal = form("The Anchor", delay: 30)
    _ = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: "Sam")

    proposal.finish()

    XCTAssertFalse(proposal.isSending)
    XCTAssertEqual(proposal.targetText, "The Anchor")
    XCTAssertEqual(proposal.delayMinutes, 30)
  }

  // B40: the database lets a lobby have one open motion. The second of two
  // proposals sent at nearly the same time is refused there.
  func testAMotionTheDatabaseRefusedAsSecondSaysThatOneIsOpen() {
    XCTAssertEqual(
      MotionProposal.failure(refusedAsSecondOpenMotion: true),
      .anotherMotionIsOpen(message: "There is already an active motion.")
    )
  }

  func testTheDatabasesRefusalReadsLikeThePhonesOwnCheck() {
    var proposal = form("The Anchor")
    let ownCheck = proposal.begin(isLobbyActive: true, hasActiveMotion: true, nickname: "Sam")

    XCTAssertEqual(ownCheck, .refused(message: MotionProposal.anotherMotionIsOpenMessage))
    XCTAssertEqual(
      MotionProposal.failure(refusedAsSecondOpenMotion: true),
      .anotherMotionIsOpen(message: MotionProposal.anotherMotionIsOpenMessage)
    )
  }

  func testAnyOtherFailureIsNotTakenForASecondMotion() {
    XCTAssertEqual(MotionProposal.failure(refusedAsSecondOpenMotion: false), .other)
  }

  func testARefusedSecondMotionKeepsTheWordsInTheField() {
    var proposal = form("The Anchor", delay: 30)
    _ = proposal.begin(isLobbyActive: true, hasActiveMotion: false, nickname: "Sam")

    // The request failed, so `created` is not called.
    proposal.finish()

    XCTAssertEqual(proposal.targetText, "The Anchor")
    XCTAssertEqual(proposal.delayMinutes, 30)
    XCTAssertFalse(proposal.isSending)
  }
}
