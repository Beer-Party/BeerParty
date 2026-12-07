import XCTest
@testable import BeerParty

/// The app's privacy manifest (`PrivacyInfo.xcprivacy`) has to be inside the
/// built app, or App Store Connect answers an upload with a warning. These
/// tests read the file from the app that the tests run in, so they also
/// notice when it is no longer copied into the app.
@MainActor
final class PrivacyManifestTests: XCTestCase {

  private func loadManifest() throws -> [String: Any] {
    // AuthViewModel is a class of the app, so this is the app's own bundle.
    let bundle = Bundle(for: AuthViewModel.self)
    let url = try XCTUnwrap(
      bundle.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
      "PrivacyInfo.xcprivacy is not in the app"
    )
    let data = try Data(contentsOf: url)
    let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
    return try XCTUnwrap(plist as? [String: Any])
  }

  func testTheAppSaysItDoesNotTrack() throws {
    let manifest = try loadManifest()
    XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
    XCTAssertEqual((manifest["NSPrivacyTrackingDomains"] as? [String])?.count, 0)
  }

  // The app uses UserDefaults twice: its own (the remembered nickname) and
  // the app group it shares with the Lock Screen buttons.
  func testUserDefaultsIsDeclaredWithBothReasons() throws {
    let manifest = try loadManifest()
    let apis = try XCTUnwrap(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
    let userDefaults = try XCTUnwrap(apis.first {
      $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults"
    })
    let reasons = Set(userDefaults["NSPrivacyAccessedAPITypeReasons"] as? [String] ?? [])
    XCTAssertEqual(reasons, ["CA92.1", "1C8F.1"])
  }

  // Every kind of data is linked to the user, not used for tracking, and
  // used for the app's own functions only.
  func testEveryCollectedKindIsLinkedAndOnlyForAppFunctionality() throws {
    let manifest = try loadManifest()
    let kinds = try XCTUnwrap(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
    XCTAssertFalse(kinds.isEmpty)
    for kind in kinds {
      let name = kind["NSPrivacyCollectedDataType"] as? String ?? "?"
      XCTAssertEqual(kind["NSPrivacyCollectedDataTypeLinked"] as? Bool, true, name)
      XCTAssertEqual(kind["NSPrivacyCollectedDataTypeTracking"] as? Bool, false, name)
      XCTAssertEqual(
        kind["NSPrivacyCollectedDataTypePurposes"] as? [String],
        ["NSPrivacyCollectedDataTypePurposeAppFunctionality"],
        name
      )
    }
  }

  // The location is the most sensitive thing the app sends; it must not
  // drop out of the list unnoticed.
  func testPreciseLocationIsDeclared() throws {
    let manifest = try loadManifest()
    let kinds = try XCTUnwrap(manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
    let names = kinds.compactMap { $0["NSPrivacyCollectedDataType"] as? String }
    XCTAssertTrue(names.contains("NSPrivacyCollectedDataTypePreciseLocation"))
  }
}
