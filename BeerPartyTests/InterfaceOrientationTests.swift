import XCTest
@testable import BeerParty

/// The app is laid out for an upright iPhone only (backlog item U15). The
/// allowed directions are a build setting that Xcode writes into the app's
/// Info.plist; these tests read that file from the app the tests run in, so
/// they notice when a sideways direction is switched on again.
@MainActor
final class InterfaceOrientationTests: XCTestCase {

  /// The Info.plist as it lies in the built app. `Bundle.infoDictionary`
  /// leaves out the entries for the kind of device it is not running on, so
  /// the file itself is read.
  private func loadAppInfo() throws -> [String: Any] {
    // AuthViewModel is a class of the app, so this is the app's own bundle.
    let bundle = Bundle(for: AuthViewModel.self)
    let url = try XCTUnwrap(
      bundle.url(forResource: "Info", withExtension: "plist"),
      "Info.plist is not in the app"
    )
    let data = try Data(contentsOf: url)
    let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
    return try XCTUnwrap(plist as? [String: Any])
  }

  func testAnIPhoneStaysUpright() throws {
    let appInfo = try loadAppInfo()
    XCTAssertEqual(
      appInfo["UISupportedInterfaceOrientations~iphone"] as? [String],
      ["UIInterfaceOrientationPortrait"]
    )
  }

  func testAnIPadMayStillTurn() throws {
    let appInfo = try loadAppInfo()
    let allowed = appInfo["UISupportedInterfaceOrientations~ipad"] as? [String] ?? []
    XCTAssertTrue(allowed.contains("UIInterfaceOrientationLandscapeLeft"))
    XCTAssertTrue(allowed.contains("UIInterfaceOrientationLandscapeRight"))
  }
}
