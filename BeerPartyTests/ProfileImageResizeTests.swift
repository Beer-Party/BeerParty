import UIKit
import XCTest
@testable import BeerParty

@MainActor
final class ProfileImageResizeTests: XCTestCase {

  /// A photo-like picture of exactly this many pixels: a few thousand
  /// rectangles in changing colours, so the JPEG is not trivially small.
  private func photoData(width: Int, height: Int) throws -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let size = CGSize(width: width, height: height)
    let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
      UIColor.darkGray.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      var seed: UInt64 = 42
      func next(_ limit: Int) -> CGFloat {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((seed >> 33) % UInt64(limit))
      }
      for _ in 0..<4000 {
        UIColor(
          red: next(256) / 255,
          green: next(256) / 255,
          blue: next(256) / 255,
          alpha: 1
        ).setFill()
        context.fill(CGRect(x: next(width), y: next(height), width: next(120) + 4, height: next(120) + 4))
      }
    }
    return try XCTUnwrap(image.jpegData(compressionQuality: 0.9))
  }

  private func pixelSize(of data: Data) throws -> (width: Int, height: Int) {
    let cgImage = try XCTUnwrap(UIImage(data: data)?.cgImage)
    return (cgImage.width, cgImage.height)
  }

  func testACameraPhotoComesOutAtMost720PixelsWide() throws {
    let camera = try photoData(width: 4000, height: 3000)

    let upload = try ProfileImageService().normalizeForUpload(camera)

    let size = try pixelSize(of: upload)
    XCTAssertEqual(size.width, 720)
    XCTAssertEqual(size.height, 540)
    XCTAssertLessThanOrEqual(upload.count, ProfileImageService.maxProfileImageBytes)
  }

  func testAnUprightPhotoIsLimitedByItsHeight() throws {
    let portrait = try photoData(width: 1500, height: 3000)

    let size = try pixelSize(of: try ProfileImageService().normalizeForUpload(portrait))

    XCTAssertEqual(size.width, 360)
    XCTAssertEqual(size.height, 720)
  }

  func testASmallPictureKeepsItsSize() throws {
    let small = try photoData(width: 600, height: 400)

    let size = try pixelSize(of: try ProfileImageService().normalizeForUpload(small))

    XCTAssertEqual(size.width, 600)
    XCTAssertEqual(size.height, 400)
  }

  func testSomethingThatIsNoPictureIsRefused() {
    XCTAssertThrowsError(try ProfileImageService().normalizeForUpload(Data("not a picture".utf8))) { error in
      guard case ProfileImageError.invalidImageData = error else {
        return XCTFail("Expected invalidImageData, got \(error)")
      }
    }
  }
}
