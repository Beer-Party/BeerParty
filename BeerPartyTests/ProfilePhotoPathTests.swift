import XCTest
@testable import BeerParty

@MainActor
final class ProfilePhotoPathTests: XCTestCase {

  private let user = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
  private let other = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!

  func testLegacyPathIsTheOneUsedBefore() {
    XCTAssertEqual(
      ProfilePhotoPath.legacyPath(userID: user),
      "11111111-2222-3333-4444-555555555555/avatar.jpg"
    )
  }

  func testNewPathIsInTheUsersFolderAndCarriesTheTime() {
    let path = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_000.9))
    XCTAssertEqual(path, "11111111-2222-3333-4444-555555555555/avatar-1800000000.jpg")
  }

  // The point of the change: a second upload gets a different link.
  func testTwoUploadsGetDifferentPaths() {
    let first = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_000))
    let second = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_060))
    XCTAssertNotEqual(first, second)
    XCTAssertNotEqual(first, ProfilePhotoPath.legacyPath(userID: user))
  }

  func testOldPhotoIsRemovedAfterAReplacement() {
    let old = ProfilePhotoPath.legacyPath(userID: user)
    let new = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_000))
    XCTAssertEqual(ProfilePhotoPath.replacedPath(old: old, new: new, userID: user), old)
  }

  func testNothingIsRemovedWhenThePathDidNotChange() {
    let path = ProfilePhotoPath.legacyPath(userID: user)
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: path, new: path, userID: user))
  }

  func testNothingIsRemovedWithoutAnOldOrANewPhoto() {
    let path = ProfilePhotoPath.legacyPath(userID: user)
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: nil, new: path, userID: user))
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: "", new: path, userID: user))
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: path, new: nil, userID: user))
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: path, new: "", userID: user))
  }

  // A stored path that points into someone else's folder is never deleted.
  func testAFileOutsideTheUsersFolderIsNeverRemoved() {
    let foreign = ProfilePhotoPath.legacyPath(userID: other)
    let new = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_000))
    XCTAssertNil(ProfilePhotoPath.replacedPath(old: foreign, new: new, userID: user))
  }

  func testFolderMatchIgnoresLetterCase() {
    let old = "\(other.uuidString.lowercased())/avatar.jpg"
    let new = ProfilePhotoPath.newPath(userID: other, at: Date(timeIntervalSince1970: 1_800_000_000))
    XCTAssertEqual(ProfilePhotoPath.replacedPath(old: old, new: new, userID: other), old)
  }

  // MARK: taking the picture down (S18)

  func testTheSavedPhotoIsRemovedWhenThePictureIsTakenDown() {
    let old = ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: 1_800_000_000))
    XCTAssertEqual(ProfilePhotoPath.removedPath(old: old, userID: user), old)
    let legacy = ProfilePhotoPath.legacyPath(userID: user)
    XCTAssertEqual(ProfilePhotoPath.removedPath(old: legacy, userID: user), legacy)
  }

  func testNothingIsRemovedWhenThereWasNoPicture() {
    XCTAssertNil(ProfilePhotoPath.removedPath(old: nil, userID: user))
    XCTAssertNil(ProfilePhotoPath.removedPath(old: "", userID: user))
  }

  func testTakingDownNeverRemovesAFileOutsideTheUsersFolder() {
    XCTAssertNil(ProfilePhotoPath.removedPath(old: ProfilePhotoPath.legacyPath(userID: other), userID: user))
  }

  // MARK: the line under the avatar

  private func line(saved: Bool, chosen: Bool, marked: Bool) -> ProfilePhotoChoice.SavedPhotoLine {
    ProfilePhotoChoice.savedPhotoLine(hasSavedPhoto: saved, hasChosenPhoto: chosen, isMarkedForRemoval: marked)
  }

  func testRemovalIsOfferedForASavedPictureOnly() {
    XCTAssertEqual(line(saved: true, chosen: false, marked: false), .offerRemoval)
    XCTAssertEqual(line(saved: false, chosen: false, marked: false), .nothing)
    XCTAssertEqual(line(saved: false, chosen: false, marked: true), .nothing)
  }

  func testAfterTheTapTheRemovalWaitsForSave() {
    XCTAssertEqual(line(saved: true, chosen: false, marked: true), .removalPending)
  }

  // A newly chosen picture has its own line ("Keep my current picture").
  func testAChosenPictureComesFirst() {
    XCTAssertEqual(line(saved: true, chosen: true, marked: false), .nothing)
    XCTAssertEqual(line(saved: true, chosen: true, marked: true), .nothing)
    XCTAssertEqual(line(saved: false, chosen: true, marked: false), .nothing)
  }

  func testSaveRemovesOnlyWhenAskedAndNothingElseWasChosen() {
    func removes(saved: Bool, chosen: Bool, marked: Bool) -> Bool {
      ProfilePhotoChoice.removesSavedPhoto(hasSavedPhoto: saved, hasChosenPhoto: chosen, isMarkedForRemoval: marked)
    }
    XCTAssertTrue(removes(saved: true, chosen: false, marked: true))
    XCTAssertFalse(removes(saved: true, chosen: false, marked: false))
    XCTAssertFalse(removes(saved: true, chosen: true, marked: true))
    XCTAssertFalse(removes(saved: false, chosen: false, marked: true))
  }

  func testTheWordsOfTheRemoval() {
    XCTAssertEqual(ProfilePhotoChoice.removeSavedTitle, "Remove my picture")
    XCTAssertEqual(ProfilePhotoChoice.keepSavedTitle, "Keep my current picture")
    XCTAssertTrue(ProfilePhotoChoice.removalNote.contains("Save Profile"))
  }

  // MARK: what the save request carries

  private func json(_ request: ProfileSaveRequest) throws -> [String: Any] {
    let data = try JSONEncoder().encode(request)
    return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
  }

  private func profile(pic: String?) -> UserProfile {
    UserProfile(
      id: user, weight: 165, age: 30, gender: "Female", profilePicPath: pic,
      shareLocationForeground: true, shareLocationBackground: false
    )
  }

  // The point of S18: without the explicit null the database keeps the path.
  func testARemovalSendsThePathAsNull() throws {
    let sent = try json(ProfileSaveRequest(profile: profile(pic: nil), removesPhoto: true))
    XCTAssertTrue(sent.keys.contains("profile_pic_path"))
    XCTAssertTrue(sent["profile_pic_path"] is NSNull)
  }

  // Also should a path still be in the profile value: "remove" wins.
  func testARemovalNeverSendsAPath() throws {
    let sent = try json(ProfileSaveRequest(profile: profile(pic: "x/avatar.jpg"), removesPhoto: true))
    XCTAssertTrue(sent["profile_pic_path"] is NSNull)
  }

  func testASaveWithAPictureSendsItsPath() throws {
    let sent = try json(ProfileSaveRequest(profile: profile(pic: "x/avatar-1.jpg"), removesPhoto: false))
    XCTAssertEqual(sent["profile_pic_path"] as? String, "x/avatar-1.jpg")
  }

  // As before this change: a save that does not touch the picture leaves
  // the column out, and sends everything else exactly as `UserProfile` does.
  func testASaveWithoutRemovalSendsWhatUserProfileSends() throws {
    for pic in [nil, "x/avatar-1.jpg"] as [String?] {
      let value = profile(pic: pic)
      let sent = try json(ProfileSaveRequest(profile: value, removesPhoto: false))
      let plainData = try JSONEncoder().encode(value)
      let plain = try XCTUnwrap(JSONSerialization.jsonObject(with: plainData) as? [String: Any])
      XCTAssertEqual(NSDictionary(dictionary: sent), NSDictionary(dictionary: plain))
    }
    let withoutPicture = try json(ProfileSaveRequest(profile: profile(pic: nil), removesPhoto: false))
    XCTAssertFalse(withoutPicture.keys.contains("profile_pic_path"))
  }

  func testTheRequestCarriesEveryColumnOfTheProfile() throws {
    let sent = try json(ProfileSaveRequest(profile: profile(pic: nil), removesPhoto: true))
    XCTAssertEqual(
      Set(sent.keys),
      ["id", "weight", "age", "gender", "profile_pic_path", "share_location_foreground", "share_location_background"]
    )
    XCTAssertEqual(sent["id"] as? String, user.uuidString)
    XCTAssertEqual(sent["age"] as? Int, 30)
    XCTAssertEqual(sent["share_location_foreground"] as? Bool, true)
  }
}
