import XCTest
@testable import BeerParty

@MainActor
final class MadeItHomeSendTests: XCTestCase {

  func testANewLobbyScreenHasNothingSentAndNothingOnItsWay() {
    let send = MadeItHomeSend()
    XCTAssertFalse(send.hasSent)
    XCTAssertFalse(send.isSending)
    XCTAssertTrue(send.maySend)
  }

  // MARK: - Loading the lobby

  func testARowFoundAtLoadCountsAsSent() {
    var send = MadeItHomeSend()
    send.loaded(found: true)
    XCTAssertTrue(send.hasSent)
    XCTAssertFalse(send.maySend)
  }

  func testNoRowAtLoadLeavesTheButton() {
    var send = MadeItHomeSend()
    send.loaded(found: false)
    XCTAssertFalse(send.hasSent)
    XCTAssertTrue(send.maySend)
  }

  func testALoadWithoutTheRowDoesNotTakeASentOneBack() {
    // A reload that started before the send finished does not have the row.
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    send.sent()
    send.finish()
    send.loaded(found: false)
    XCTAssertTrue(send.hasSent)
  }

  func testALoadDoesNotEndASendThatIsOnItsWay() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    send.loaded(found: false)
    XCTAssertTrue(send.isSending)
    XCTAssertFalse(send.maySend)
  }

  // MARK: - Sending

  func testBeginMarksTheRequestAsOnItsWay() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    XCTAssertTrue(send.isSending)
    XCTAssertFalse(send.hasSent)
    XCTAssertFalse(send.maySend)
  }

  func testASecondTapWhileSendingIsRefused() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    XCTAssertFalse(send.begin())
    XCTAssertTrue(send.isSending)
  }

  func testASendThatWorkedIsSentAndNoLongerOnItsWay() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    send.sent()
    XCTAssertTrue(send.hasSent)
    send.finish()
    XCTAssertTrue(send.hasSent)
    XCTAssertFalse(send.isSending)
    XCTAssertFalse(send.maySend)
  }

  func testAfterASendThatWorkedNoFurtherOneBegins() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    send.sent()
    send.finish()
    XCTAssertFalse(send.begin())
    XCTAssertFalse(send.isSending)
  }

  func testASendThatFailedLeavesTheButtonWorking() {
    var send = MadeItHomeSend()
    XCTAssertTrue(send.begin())
    send.finish()
    XCTAssertFalse(send.hasSent)
    XCTAssertFalse(send.isSending)
    XCTAssertTrue(send.maySend)
    XCTAssertTrue(send.begin())
  }

  func testBeginIsRefusedWhenTheRowWasFoundAtLoad() {
    var send = MadeItHomeSend()
    send.loaded(found: true)
    XCTAssertFalse(send.begin())
    XCTAssertFalse(send.isSending)
  }
}
