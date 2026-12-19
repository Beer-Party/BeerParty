import XCTest
@testable import BeerParty

@MainActor
final class QuickAddContextWriteTests: XCTestCase {
  private let lobby = UUID(uuidString: "AAAAAAAA-0000-0000-0000-000000000001")!
  private let user = UUID(uuidString: "BBBBBBBB-0000-0000-0000-000000000002")!
  private let motion = UUID(uuidString: "CCCCCCCC-0000-0000-0000-000000000003")!
  private let writtenAt = Date(timeIntervalSince1970: 1_800_000_000)

  private func context(
    lobbyID: UUID? = nil,
    lobbyName: String = "Friday",
    userID: UUID? = nil,
    token: String = "token-1",
    url: String = "https://example.test",
    anonKey: String = "anon",
    custom: QuickAddDrinkPreset? = nil,
    motionID: UUID? = nil,
    motionText: String? = nil,
    showsVote: Bool? = false,
    updatedAt: Date? = nil
  ) -> LobbyQuickAddContext {
    LobbyQuickAddContext(
      lobbyID: lobbyID ?? lobby,
      lobbyName: lobbyName,
      userID: userID ?? user,
      accessToken: token,
      supabaseURL: url,
      supabaseAnonKey: anonKey,
      lastCustomPreset: custom,
      activeMotionID: motionID,
      activeMotionTargetText: motionText,
      shouldShowMotionVote: showsVote,
      updatedAt: updatedAt ?? writtenAt
    )
  }

  private func same(_ saved: LobbyQuickAddContext?, _ wanted: LobbyQuickAddContext) -> Bool {
    QuickAddContextWrite.saysTheSame(saved, as: wanted)
  }

  // MARK: the saved context

  func testNothingSavedIsNeverTheSame() {
    XCTAssertFalse(same(nil, context()))
  }

  // The case of the backlog item: the 30-second refresh with nothing new.
  func testTheSameValuesAreTheSameWhateverTheTimeOfWriting() {
    XCTAssertTrue(same(context(), context(updatedAt: writtenAt.addingTimeInterval(30))))
    XCTAssertTrue(same(
      context(motionID: motion, motionText: "Bar Nine", showsVote: true),
      context(motionID: motion, motionText: "Bar Nine", showsVote: true, updatedAt: writtenAt.addingTimeInterval(3000))
    ))
  }

  func testEachValueTheButtonsUseCounts() {
    let saved = context()
    XCTAssertFalse(same(saved, context(lobbyID: UUID())))
    XCTAssertFalse(same(saved, context(lobbyName: "Saturday")))
    XCTAssertFalse(same(saved, context(userID: UUID())))
    // The hourly new sign-in token must reach the buttons.
    XCTAssertFalse(same(saved, context(token: "token-2")))
    XCTAssertFalse(same(saved, context(url: "https://other.test")))
    XCTAssertFalse(same(saved, context(anonKey: "other")))
    XCTAssertFalse(same(saved, context(custom: QuickAddDrinkPreset(id: "custom", name: "Spritz", volumeMl: 200, abv: 8))))
    XCTAssertFalse(same(saved, context(motionID: motion, motionText: "Bar Nine", showsVote: true)))
  }

  func testAChangedCustomButtonIsNotTheSame() {
    let spritz = QuickAddDrinkPreset(id: "custom", name: "Spritz", volumeMl: 200, abv: 8)
    let bigSpritz = QuickAddDrinkPreset(id: "custom", name: "Spritz", volumeMl: 400, abv: 8)
    XCTAssertTrue(same(context(custom: spritz), context(custom: spritz)))
    XCTAssertFalse(same(context(custom: spritz), context(custom: bigSpritz)))
    XCTAssertFalse(same(context(custom: spritz), context(custom: nil)))
  }

  // The update that matters: a new motion must show "Aye" and "Neigh".
  func testANewMotionIsNotTheSame() {
    let saved = context()
    let wanted = context(motionID: motion, motionText: "Bar Nine", showsVote: true)
    XCTAssertFalse(same(saved, wanted))
    XCTAssertFalse(same(
      context(motionID: motion, motionText: "Bar Nine", showsVote: true),
      context(motionID: UUID(), motionText: "Bar Nine", showsVote: true)
    ))
    XCTAssertFalse(same(
      context(motionID: motion, motionText: "Bar Nine", showsVote: true),
      context(motionID: motion, motionText: "Bar Ten", showsVote: true)
    ))
  }

  // After a vote from the Lock Screen the widget saved "do not show". The
  // app's next request says the same (the vote is in the list by then), so
  // nothing is written and the buttons stay hidden.
  func testAfterAVoteFromTheLockScreenTheButtonsStayHidden() {
    let shown = context(motionID: motion, motionText: "Bar Nine", showsVote: true)
    let hiddenByWidget = shown.hidingMotionVote(now: writtenAt.addingTimeInterval(40))
    let appAfterTheVote = context(motionID: motion, motionText: "Bar Nine", showsVote: false)

    XCTAssertTrue(same(hiddenByWidget, appAfterTheVote))
    XCTAssertEqual(hiddenByWidget.shouldShowMotionVote, false)
  }

  // A refresh that has not seen the vote yet still says "show": that is a
  // difference, as it was before this change.
  func testARequestThatStillShowsTheVoteIsADifference() {
    let shown = context(motionID: motion, motionText: "Bar Nine", showsVote: true)
    let hiddenByWidget = shown.hidingMotionVote(now: writtenAt.addingTimeInterval(40))
    XCTAssertFalse(same(hiddenByWidget, shown))
  }

  func testAContextWithoutTheVoteValueMeansDoNotShow() {
    XCTAssertTrue(same(context(showsVote: nil), context(showsVote: false)))
    XCTAssertFalse(same(context(showsVote: nil), context(showsVote: true)))
  }

  // MARK: the running activity

  private func updates(changed: Bool, staleInMinutes: Double?) -> Bool {
    QuickAddContextWrite.updatesActivity(
      contextChanged: changed,
      staleDate: staleInMinutes.map { writtenAt.addingTimeInterval($0 * 60) },
      now: writtenAt
    )
  }

  func testAChangedContextAlwaysUpdatesTheActivity() {
    XCTAssertTrue(updates(changed: true, staleInMinutes: 120))
    XCTAssertTrue(updates(changed: true, staleInMinutes: nil))
  }

  func testAnUnchangedContextLeavesAFreshActivityAlone() {
    XCTAssertFalse(updates(changed: false, staleInMinutes: 120))
    XCTAssertFalse(updates(changed: false, staleInMinutes: 60))
  }

  // About once an hour, so the stale date (two hours ahead) never passes.
  func testAnActivityIsRenewedBeforeItsStaleDate() {
    XCTAssertTrue(updates(changed: false, staleInMinutes: 59.5))
    XCTAssertTrue(updates(changed: false, staleInMinutes: 1))
    XCTAssertTrue(updates(changed: false, staleInMinutes: -30))
    XCTAssertTrue(updates(changed: false, staleInMinutes: nil))
  }

  func testTheRenewalComesBeforeTheStaleDateSetAtTheLastUpdate() {
    XCTAssertLessThan(
      QuickAddContextWrite.renewsWhenStaleDateIsNearerThan,
      QuickAddContextWrite.staleDateAhead
    )
  }
}
