import XCTest
@testable import BeerParty

/// The app is laid out for an upright iPhone only (backlog item U15). The
/// allowed directions are a build setting that Xcode writes into the app's
/// Info.plist; these tests read that file from the app the tests run in, so
/// they notice when a sideways direction is switched on again.
@MainActor
final class InterfaceOrientationTests: XCTestCase {

  // AuthViewModel is a class of the app, so this is the app's own bundle.
  private var appInfo: [String: Any] {
    Bundle(for: AuthViewModel.self).infoDictionary ?? [:]
  }

  func testAnIPhoneStaysUpright() {
    XCTAssertEqual(
      appInfo["UISupportedInterfaceOrientations~iphone"] as? [String],
      ["UIInterfaceOrientationPortrait"]
    )
  }

  func testAnIPadMayStillTurn() {
    let allowed = appInfo["UISupportedInterfaceOrientations~ipad"] as? [String] ?? []
    XCTAssertTrue(allowed.contains("UIInterfaceOrientationLandscapeLeft"))
    XCTAssertTrue(allowed.contains("UIInterfaceOrientationLandscapeRight"))
  }
}
