import Foundation
import UIKit
import Supabase

enum ProfileImageError: LocalizedError {
  case invalidImageData
  case unableToCompress
  case imageTooLarge

  var errorDescription: String? {
    switch self {
    case .invalidImageData:
      return "Selected file is not a valid image."
    case .unableToCompress:
      return "Could not compress image. Please choose a different photo."
    case .imageTooLarge:
      return "Image is too large. Please pick a smaller photo."
    }
  }
}

struct ProfileImageService {
  static let maxProfileImageBytes = 300 * 1024
  /// The longest side of an uploaded photo, in pixels. It is shown at 32 to
  /// about 100 points, so this is enough for every screen.
  static let maxProfileImageSide: CGFloat = 720
  private let bucketName = "profile_pics"

  func normalizeForUpload(_ rawData: Data) throws -> Data {
    guard let image = UIImage(data: rawData) else {
      throw ProfileImageError.invalidImageData
    }

    let resized = resize(image: image, maxDimension: Self.maxProfileImageSide)

    var quality: CGFloat = 0.82
    while quality >= 0.35 {
      if let jpeg = resized.jpegData(compressionQuality: quality), jpeg.count <= Self.maxProfileImageBytes {
        return jpeg
      }
      quality -= 0.12
    }

    throw ProfileImageError.imageTooLarge
  }

  // Uploads under a new file name, so the photo's link changes and no phone or
  // cache keeps showing the old picture. Returns the path to save in the profile.
  func uploadProfileImage(_ imageData: Data, userId: UUID, at date: Date = Date()) async throws -> String {
    let newPath = ProfilePhotoPath.newPath(userID: userId, at: date)

    do {
      _ = try await supabase.storage
        .from(bucketName)
        .upload(
          newPath,
          data: imageData,
          options: FileOptions(contentType: "image/jpeg", upsert: true)
        )
      return newPath
    } catch {
      // The bucket's rules are not in the repo. If they only allow the old file
      // name, save there as before rather than fail the whole profile save.
      let legacyPath = ProfilePhotoPath.legacyPath(userID: userId)
      _ = try await supabase.storage
        .from(bucketName)
        .upload(
          legacyPath,
          data: imageData,
          options: FileOptions(contentType: "image/jpeg", upsert: true)
        )
      return legacyPath
    }
  }

  // Deletes a photo that the profile no longer points at. Best effort: a file
  // that could not be deleted is left behind and nothing is shown to the user.
  func removeProfileImage(path: String) async {
    _ = try? await supabase.storage.from(bucketName).remove(paths: [path])
  }

  func publicImageURL(for path: String?) -> URL? {
    guard let path, !path.isEmpty else { return nil }
    return try? supabase.storage.from(bucketName).getPublicURL(path: path)
  }

  private func resize(image: UIImage, maxDimension: CGFloat) -> UIImage {
    let originalSize = image.size
    let longestSide = max(originalSize.width, originalSize.height)
    guard longestSide > maxDimension else { return image }

    let scale = maxDimension / longestSide
    let targetSize = CGSize(
      width: (originalSize.width * scale).rounded(),
      height: (originalSize.height * scale).rounded()
    )

    // One pixel per point, so the target size is the size of the file. Left
    // to itself the renderer uses the screen's scale: on a current iPhone a
    // "720" photo came out 2160 pixels wide, nine times the data.
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
    return renderer.image { _ in
      image.draw(in: CGRect(origin: .zero, size: targetSize))
    }
  }
}
