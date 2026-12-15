import XCTest
@testable import BeerParty

@MainActor
final class UnsavedPhotoUploadsTests: XCTestCase {

  private let user = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
  private let other = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
  private let photoA = Data([1, 2, 3])
  private let photoB = Data([4, 5, 6])

  private func path(_ seconds: TimeInterval) -> String {
    ProfilePhotoPath.newPath(userID: user, at: Date(timeIntervalSince1970: seconds))
  }

  func testNothingToReuseOrDeleteAtFirst() {
    let uploads = UnsavedPhotoUploads()
    XCTAssertNil(uploads.pathToReuse(for: photoA))
    XCTAssertEqual(uploads.leftovers(saved: nil, userID: user), [])
  }

  // The point of S15: a second "Save" with the same photo uploads nothing.
  func testTheSamePhotoIsNotUploadedASecondTime() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    XCTAssertEqual(uploads.pathToReuse(for: photoA), path(1_800_000_000))
  }

  func testAnotherPhotoIsUploaded() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    XCTAssertNil(uploads.pathToReuse(for: photoB))
  }

  func testAReusedFileThatFailsAgainIsKeptOnce() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    XCTAssertEqual(uploads.paths, [path(1_800_000_000)])
    XCTAssertEqual(uploads.pathToReuse(for: photoA), path(1_800_000_000))
  }

  // When the save works with the reused file, that file is the profile's
  // photo and must stay.
  func testTheSavedFileIsNotALeftover() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    XCTAssertEqual(uploads.leftovers(saved: path(1_800_000_000), userID: user), [])
  }

  // Photo A failed, the user chose photo B, that failed too, then B was saved.
  func testFilesOfEarlierTriesGoOnceASaveWorks() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    uploads.saveFailed(photo: photoB, path: path(1_800_000_060))
    XCTAssertEqual(uploads.pathToReuse(for: photoB), path(1_800_000_060))
    XCTAssertNil(uploads.pathToReuse(for: photoA))
    XCTAssertEqual(
      uploads.leftovers(saved: path(1_800_000_060), userID: user),
      [path(1_800_000_000)]
    )
  }

  // The chosen photo was removed again and the profile saved with the photo
  // it had before: the file of the failed try goes.
  func testAFailedUploadGoesWhenTheProfileKeepsItsOldPhoto() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    let saved = ProfilePhotoPath.legacyPath(userID: user)
    XCTAssertEqual(uploads.leftovers(saved: saved, userID: user), [path(1_800_000_000)])
    XCTAssertEqual(uploads.leftovers(saved: nil, userID: user), [path(1_800_000_000)])
  }

  // The upload fell back to `avatar.jpg`, which is the saved photo's name:
  // the profile still points at it, so it is never deleted as a leftover.
  func testTheFallbackNameIsKeptWhileTheProfilePointsAtIt() {
    var uploads = UnsavedPhotoUploads()
    let legacy = ProfilePhotoPath.legacyPath(userID: user)
    uploads.saveFailed(photo: photoA, path: legacy)
    XCTAssertEqual(uploads.leftovers(saved: legacy, userID: user), [])
  }

  // Two photos under the same name (two tries within one second): the name
  // is kept once and holds the newer photo.
  func testTheSameNameTwiceHoldsTheNewerPhoto() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: path(1_800_000_000))
    uploads.saveFailed(photo: photoB, path: path(1_800_000_000))
    XCTAssertEqual(uploads.paths, [path(1_800_000_000)])
    XCTAssertNil(uploads.pathToReuse(for: photoA))
    XCTAssertEqual(uploads.pathToReuse(for: photoB), path(1_800_000_000))
  }

  func testAFileOutsideTheUsersFolderIsNeverALeftover() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: ProfilePhotoPath.legacyPath(userID: other))
    XCTAssertEqual(uploads.leftovers(saved: nil, userID: user), [])
  }

  func testAnEmptyPathIsNotKept() {
    var uploads = UnsavedPhotoUploads()
    uploads.saveFailed(photo: photoA, path: "")
    XCTAssertNil(uploads.pathToReuse(for: photoA))
    XCTAssertEqual(uploads.paths, [])
  }
}
