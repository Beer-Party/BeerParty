import SwiftUI

/// Shown under "Your Lobbies" on the hub when the user is in no lobby: what the
/// app is waiting for and which of the two buttons above to use.
struct LobbyListEmptyState: View {
  var body: some View {
    VStack(spacing: 10) {
      bubble

      Text("No lobbies yet")
        .font(.system(.headline, design: .rounded))

      Text("Tap “Make Lobby” to start one and share its invite code, or “Join Lobby” to enter a friend's code.")
        .font(.system(.footnote, design: .rounded))
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 18)
    .padding(.horizontal, 8)
    .accessibilityElement(children: .combine)
  }

  /// The symbol in a glossy aqua bubble, made like the theme's main button
  /// (`AeroGlossButtonStyle`): the same two blues, light on the upper half, a
  /// bright edge and an aqua glow.
  private var bubble: some View {
    Image(systemName: "party.popper.fill")
      .font(.system(size: 28))
      .foregroundStyle(.white)
      .frame(width: 64, height: 64)
      .background(
        LinearGradient(
          colors: [AeroTheme.buttonTop, AeroTheme.buttonBottom],
          startPoint: .top,
          endPoint: .bottom
        ),
        in: Circle()
      )
      .overlay(
        Circle()
          .fill(
            LinearGradient(
              colors: [.white.opacity(0.38), .white.opacity(0.06), .clear],
              startPoint: .top,
              endPoint: .center
            )
          )
          .allowsHitTesting(false)
      )
      .overlay(
        Circle()
          .strokeBorder(.white.opacity(0.45), lineWidth: 1)
          .allowsHitTesting(false)
      )
      .shadow(color: AeroTheme.aqua.opacity(0.45), radius: 10, x: 0, y: 4)
      .accessibilityHidden(true)
  }
}
