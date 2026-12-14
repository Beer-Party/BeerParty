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
            .foregroundStyle(AeroTheme.aqua)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
              AeroTheme.aqua.opacity(0.16),
              in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .padding(.horizontal, 18)
        }

        ForEach(LobbyActions.items(for: state), id: \.kind) { item in
          actionButton(item)
        }
      }
      .listRowBackground(Color.clear)
    }
  }

  /// One palette for the whole section (issue #147): the main action is the
  /// theme's glossy aqua button, the others are plain glass. Which is which
  /// is decided by `LobbyActions.emphasis`.
  @ViewBuilder
  private func actionButton(_ item: LobbyActions.Item) -> some View {
    switch LobbyActions.emphasis(for: item.kind) {
    case .main:
      // The gloss button dims itself when it is off.
      Button {
        onAction(item.kind)
      } label: {
        label(for: item)
      }
      .buttonStyle(AeroGlossButtonStyle())
      .padding(.horizontal, 18)
      .disabled(item.isDisabled)
    case .quiet:
      glassButton(item, words: .white)
    case .warning:
      glassButton(item, words: AeroTheme.coral)
    }
  }

  /// A button of plain glass. The glass style does not dim by itself, so it
  /// is done here.
  private func glassButton(_ item: LobbyActions.Item, words: Color) -> some View {
    Button {
      onAction(item.kind)
    } label: {
      label(for: item)
        .foregroundStyle(words)
    }
    .buttonStyle(LiquidGlassButtonStyle())
    .padding(.horizontal, 18)
    .opacity(item.isDisabled ? 0.45 : 1)
    .disabled(item.isDisabled)
  }

  /// The same size for every button of the section, and for the "You made
  /// it home" line that takes a button's place.
  private func label(for item: LobbyActions.Item) -> some View {
    Text(item.title)
      .font(.system(.headline, design: .rounded))
      .frame(maxWidth: .infinity)
      .frame(height: 56)
  }
}
