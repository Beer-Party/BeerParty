import SwiftUI
import MapKit
import CoreLocation

/// The "Member Map" section of the lobby screen: the map with a pin for each
/// member who shares a live location, the button that brings them all back
/// into view, and the two switches for the user's own sharing. It only shows
/// them; the lobby screen owns the locations, moves the map and saves the
/// switches.
struct MemberMapSection: View {
  /// False while the app is in the background; the map is not drawn then.
  let isAppActive: Bool
  /// The members with a live location.
  let rows: [MemberLocationData]
  @Binding var mapPosition: MapCameraPosition
  @Binding var sharesInForeground: Bool
  @Binding var sharesInBackground: Bool
  /// True when sharing is switched on but paused since "Made it home".
  let showsPausedHint: Bool
  /// True when sharing is switched on but iOS gives the app no location.
  let showsSettingsHint: Bool
  let onRecentre: () -> Void
  /// Called after each of the two switches was changed.
  let onForegroundSharingChange: () -> Void
  let onBackgroundSharingChange: () -> Void

  private let imageService = ProfileImageService()

  var body: some View {
    Section("Member Map") {
      if !isAppActive {
        Text("Map pauses while app is in background.")
          .foregroundStyle(.secondary)
      } else if rows.isEmpty {
        Text("No live member locations yet.")
          .foregroundStyle(.secondary)
      } else {
        Map(position: $mapPosition) {
          ForEach(rows) { row in
            Annotation(
              row.nickname,
              coordinate: CLLocationCoordinate2D(latitude: row.lat, longitude: row.lng)
            ) {
              VStack(spacing: 4) {
                mapAvatar(for: row.profilePicPath)
                Text(row.nickname)
                  .font(.caption2)
                  .lineLimit(1)
              }
            }
          }
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
          RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(Color.white.opacity(0.28), lineWidth: 1)
            .allowsHitTesting(false)
        )
        .overlay(alignment: .topTrailing) {
          Button {
            onRecentre()
          } label: {
            Image(systemName: "scope")
              .font(.body.weight(.semibold))
              .padding(8)
              .background(.thinMaterial, in: Circle())
          }
          .buttonStyle(.borderless)
          .padding(8)
          .accessibilityLabel("Re-centre map on members")
        }
      }

      Toggle("Share my location in foreground", isOn: $sharesInForeground)
        .onChange(of: sharesInForeground) { _, _ in
          onForegroundSharingChange()
        }

      if showsPausedHint {
        Text(MadeItHomeSharing.pausedHint)
          .font(.footnote)
          .foregroundStyle(.secondary)
      }

      Toggle("Share my location in background", isOn: $sharesInBackground)
        .disabled(!sharesInForeground)
        .onChange(of: sharesInBackground) { _, _ in
          onBackgroundSharingChange()
        }

      if showsSettingsHint {
        Text(LocationTrackingPlan.settingsHint)
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }

  @ViewBuilder
  private func mapAvatar(for profilePicPath: String?) -> some View {
    if let url = imageService.publicImageURL(for: profilePicPath) {
      AsyncImage(url: url) { phase in
        switch phase {
        case .success(let image):
          image
            .resizable()
            .scaledToFill()
        default:
          Image(systemName: "person.crop.circle.fill")
            .resizable()
            .scaledToFill()
            .symbolRenderingMode(.hierarchical)
        }
      }
      .frame(width: 38, height: 38)
      .clipShape(Circle())
      .overlay(Circle().stroke(Color.white, lineWidth: 2))
      .shadow(radius: 2)
    } else {
      Image(systemName: "person.crop.circle.fill")
        .resizable()
        .scaledToFill()
        .symbolRenderingMode(.hierarchical)
        .frame(width: 38, height: 38)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white, lineWidth: 2))
        .shadow(radius: 2)
    }
  }
}
