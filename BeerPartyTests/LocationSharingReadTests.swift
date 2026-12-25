import XCTest
@testable import BeerParty

@MainActor
final class LocationSharingReadTests: XCTestCase {

  private func rows(_ json: String) throws -> [LocationSharingRow] {
    try JSONDecoder().decode([LocationSharingRow].self, from: Data(json.utf8))
  }

  func testAsksForTheTwoSwitchesOnly() {
    XCTAssertEqual(
      LocationSharingRead.columns,
      "share_location_foreground,share_location_background"
    )
  }

  func testReadsBothSwitches() throws {
    let answer = try rows(#"[{"share_location_foreground":true,"share_location_background":false}]"#)

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: true, shareBackground: false)
    )
  }

  func testReadsBackgroundSharing() throws {
    let answer = try rows(#"[{"share_location_foreground":true,"share_location_background":true}]"#)

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: true, shareBackground: true)
    )
  }

  func testNoProfileRowIsBothOff() throws {
    let answer = try rows("[]")

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: false, shareBackground: false)
    )
  }

  func testASwitchThatWasNeverSetIsOff() throws {
    let answer = try rows(#"[{"share_location_foreground":null,"share_location_background":true}]"#)

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: false, shareBackground: true)
    )
  }

  func testAMissingColumnIsOff() throws {
    let answer = try rows(#"[{"share_location_foreground":true}]"#)

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: true, shareBackground: false)
    )
  }

  func testARowWithOtherColumnsIsStillRead() throws {
    let answer = try rows(
      #"[{"id":"7B2F1C7E-0000-4000-8000-000000000001","weight":null,"share_location_foreground":true,"share_location_background":true}]"#
    )

    XCTAssertEqual(
      LocationSharingRead.settings(in: answer),
      LocationSharingSettings(shareForeground: true, shareBackground: true)
    )
  }

  func testNoRowIsAnAnswerAndNotAFailedRequest() throws {
    // `LocationSettingsLoad` keeps the earlier switches only when the
    // request failed (nil). An empty answer is an answer.
    let settings = LocationSharingRead.settings(in: try rows("[]"))

    XCTAssertEqual(
      LocationSettingsLoad.step(loaded: settings, hasEarlierSettings: true),
      .use(LocationSharingSettings(shareForeground: false, shareBackground: false))
    )
  }
}
