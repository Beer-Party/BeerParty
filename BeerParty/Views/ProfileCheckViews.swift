import SwiftUI

/// What the app shows right after sign-in or launch, while it asks whether
/// this user has a profile. Usually on screen for less than a second.
struct ProfileCheckProgressView: View {
  var body: some View {
    VStack(spacing: 14) {
      ProgressView()
        .controlSize(.large)
        .tint(AeroTheme.aqua)

      Text("Checking profile...")
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }
    .fontDesign(.rounded)
    .accessibilityElement(children: .combine)
  }
}

/// Shown when that question got no answer (offline, timeout, server error):
/// one glass pane with what happened and the glossy button to ask again.
/// Under it a quiet way out, for someone who would rather sign in again or
/// use another account than wait.
struct ProfileCheckFailedView: View {
  let onRetry: () -> Void
  let onSignOut: () -> Void

  var body: some View {
    VStack(spacing: 14) {
      Image(systemName: "wifi.exclamationmark")
        .font(.system(size: 40, weight: .semibold))
        .foregroundStyle(AeroTheme.aqua)
        .accessibilityHidden(true)

      Text("Couldn't load your profile")
        .font(.title3.weight(.bold))
        .multilineTextAlignment(.center)

      Text("Check your connection and try again.")
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

      Button("Try again", action: onRetry)
        .buttonStyle(AeroGlossButtonStyle())
        .padding(.top, 6)

      Button("Sign out", action: onSignOut)
        .font(.footnote.weight(.semibold))
        .foregroundStyle(AeroTheme.aqua)
        .buttonStyle(.plain)
        .padding(.top, 2)
    }
    .padding(24)
    .frame(maxWidth: 420)
    .aeroCard()
    .padding(24)
    .fontDesign(.rounded)
  }
}
