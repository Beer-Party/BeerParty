import XCTest
@testable import BeerParty

@MainActor
final class HubProfilePhotoTests: XCTestCase {

  private func rows(_ json: String) throws -> [HubProfilePhotoRow] {
    try JSONDecoder().decode([HubProfilePhotoRow].self, from: Data(json.utf8))
  }

  func testTheHubAsksForThePhotoPathAlone() {
    XCTAssertEqual(HubProfilePhoto.columns, "profile_pic_path")
  }

  func testARowWithOnlyThePhotoColumnGivesItsPath() throws {
    let decoded = try rows(#"[{"profile_pic_path":"user-1/avatar.jpg"}]"#)

    XCTAssertEqual(HubProfilePhoto.path(in: decoded), "user-1/avatar.jpg")
  }

  func testARowWithoutAPhotoGivesNone() throws {
    XCTAssertNil(HubProfilePhoto.path(in: try rows(#"[{"profile_pic_path":null}]"#)))
    XCTAssertNil(HubProfilePhoto.path(in: try rows(#"[{}]"#)))
  }

  func testAnEmptyPathIsNoPhoto() throws {
    XCTAssertNil(HubProfilePhoto.path(in: try rows(#"[{"profile_pic_path":""}]"#)))
  }

  func testNoProfileRowGivesNoPhotoAndIsNoError() throws {
    XCTAssertNil(HubProfilePhoto.path(in: try rows("[]")))
  }

  // Columns the hub did not ask for, should the server send them, are
  // ignored; an empty one among them does not take the photo away.
  func testOtherColumnsDoNotMatter() throws {
    let decoded = try rows(
      #"[{"id":"00000000-0000-0000-0000-000000000001","weight":null,"age":null,"gender":null,"profile_pic_path":"user-1/avatar.jpg"}]"#
    )

    XCTAssertEqual(HubProfilePhoto.path(in: decoded), "user-1/avatar.jpg")
  }
}
