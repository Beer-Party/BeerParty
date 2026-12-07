import SwiftUI

/// The "Lobby Actions" section of the lobby screen: "Made it home" (or the
/// line that says it was sent), and closing, deleting or leaving the lobby.
/// It only draws the buttons that `LobbyActions` decides on; the lobby screen
/// does the work, including the second confirming tap.
struct LobbyActionsSection: View {
  let state: LobbyActions.Situation
  let onAction: (LobbyActions.Kind) -> Void

  var body: some View {
    Section("Lobby Actions") {
      VStack(spacing: 16) {
        if LobbyActions.showsMadeItHomeSentLine(for: state) {
          // Once is enough: every further send would announce it again on
          // every phone in the lobby.
          Label(MadeItHomeOnce.sentLine, systemImage: "checkmark.circle.fill")
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(AeroTheme.leaf)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
              AeroTheme.leaf.opacity(0.14),
              in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay(
              RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(AeroTheme.leaf.opacity(0.40), lineWidth: 1)
            )
            .padding(.horizontal, 18)
        }

        ForEach(LobbyActions.items(for: state), id: \.kind) { item in
          actionGlassButton(item)
        }
      }
      .listRowBackground(Color.clear)
    }
  }

  /// The colour each action glows in, from the theme: the good news in the
  /// app's own aqua, the end of the evening in dusk, and the two that take
  /// something away in the warm tones.
  private func glow(for kind: LobbyActions.Kind) -> Color {
    switch kind {
    case .madeItHome: return AeroTheme.aqua
    case .closingTime: return AeroTheme.dusk
    case .deleteLobby: return AeroTheme.coral
    case .leaveLobby: return AeroTheme.amber
    }
  }

  private func actionGlassButton(_ item: LobbyActions.Item) -> some View {
    let tint = glow(for: item.kind)
    // Glass tinted with the action's colour; the text stays white so it reads
    // on every tint.
    return Button {
      onAction(item.kind)
    } label: {
      Text(item.title)
        .font(.system(.headline, design: .rounded))
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 56)
    }
    .buttonStyle(LiquidGlassButtonStyle())
    .background(
      // Tinted glass, the colour stronger at the top and fading downwards,
      // as on the theme's main button.
      LinearGradient(
        colors: [tint.opacity(0.42), tint.opacity(0.20)],
        startPoint: .top,
        endPoint: .bottom
      ),
      in: RoundedRectangle(cornerRadius: 14, style: .continuous)
    )
    .padding(.horizontal, 18)
    .shadow(color: tint.opacity(0.35), radius: 8, x: 0, y: 0)
    .opacity(item.isDisabled ? 0.45 : 1)
    .disabled(item.isDisabled)
  }
}
