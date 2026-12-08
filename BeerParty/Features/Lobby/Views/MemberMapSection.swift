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
  /// The signed-in user: their own pin is green and called "You".
  let currentUserID: UUID?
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
        hint(symbol: "moon.zzz.fill", text: "Map pauses while app is in background.")
      } else if rows.isEmpty {
        hint(symbol: "location.slash.fill", text: "No live member locations yet.")
      } else {
        Map(position: $mapPosition) {
          ForEach(rows) { row in
            Annotation(
              row.nickname,
              coordinate: CLLocationCoordinate2D(latitude: row.lat, longitude: row.lng)
            ) {
              pin(for: row)
            }
            // The pin carries the name itself, on glass; the map's own grey
            // title under it would say it a second time.
            .annotationTitles(.hidden)
          }
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
          RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(
              LinearGradient(
                colors: [.white.opacity(0.50), .white.opacity(0.10)],
                startPoint: .top,
                endPoint: .bottom
              ),
              lineWidth: 1
            )
            .allowsHitTesting(false)
        )
        .overlay(alignment: .topTrailing) {
          Button {
            onRecentre()
          } label: {
            Image(systemName: "scope")
              .font(.body.weight(.semibold))
              .foregroundStyle(AeroTheme.aqua)
              .padding(8)
              .background(.thinMaterial, in: Circle())
              .overlay(
                Circle()
                  .strokeBorder(Color.white.opacity(0.45), lineWidth: 1)
                  .allowsHitTesting(false)
              )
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

  /// A line that stands in for the map, with a dimmed bubble in front.
  private func hint(symbol: String, text: String) -> some View {
    HStack(spacing: 10) {
      AeroBubble(symbol: symbol, tone: AeroTheme.aqua)
        .opacity(0.55)
      Text(text)
        .foregroundStyle(.secondary)
    }
  }

  /// One member on the map: the photo in a glowing ring and the name on a
  /// small pane of dark glass, readable on any map colour. Aqua for the
  /// others, green for the user's own pin.
  private func pin(for row: MemberLocationData) -> some View {
    let tone = MemberMapPins.isOwn(row, currentUserID: currentUserID) ? AeroTheme.leaf : AeroTheme.aqua
    return VStack(spacing: 4) {
      avatarImage(for: row.profilePicPath)
        .frame(width: 38, height: 38)
        .background(AeroTheme.ocean)
        .clipShape(Circle())
        .overlay(
          Circle()
            .strokeBorder(
              LinearGradient(colors: [.white, tone], startPoint: .top, endPoint: .bottom),
              lineWidth: 2.5
            )
        )
        .shadow(color: tone.opacity(0.60), radius: 5, x: 0, y: 2)

      Text(MemberMapPins.caption(for: row, currentUserID: currentUserID))
        .font(.caption2.weight(.semibold))
        .fontDesign(.rounded)
        .lineLimit(1)
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(AeroTheme.abyss.opacity(0.78), in: Capsule())
        .overlay(
          Capsule()
            .strokeBorder(tone.opacity(0.65), lineWidth: 1)
        )
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(MemberMapPins.spokenLabel(for: row, currentUserID: currentUserID, now: Date()))
  }

  @ViewBuilder
  private func avatarImage(for profilePicPath: String?) -> some View {
    if let url = imageService.publicImageURL(for: profilePicPath) {
      AsyncImage(url: url) { phase in
        switch phase {
        case .success(let image):
          image
            .resizable()
            .scaledToFill()
        default:
          placeholderAvatar
        }
      }
    } else {
      placeholderAvatar
    }
  }

  private var placeholderAvatar: some View {
    Image(systemName: "person.crop.circle.fill")
      .resizable()
      .scaledToFill()
      .symbolRenderingMode(.hierarchical)
      .foregroundStyle(.white)
  }
}
