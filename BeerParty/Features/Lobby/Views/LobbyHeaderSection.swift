import SwiftUI

/// The header of the lobby screen: the lobby's name, the "ACTIVE" / "CLOSED"
/// pill and the invite code (reveal it for a moment, share it). It only shows
/// them; the lobby screen fetches the code and hides it again.
struct LobbyHeaderSection: View {
  let lobbyName: String
  let isLobbyActive: Bool
  /// True while the invite code is being fetched.
  let isRevealingInviteCode: Bool
  /// The code while it is shown; the lobby screen clears it after a moment.
  let revealedInviteCode: String?
  /// The code once it has been fetched; it stays, so that it can be shared
  /// after the line above has gone again.
  let shareableInviteCode: String?
  let onRevealInviteCode: () -> Void

  var body: some View {
    Section {
      Text(lobbyName)
        .font(.system(.largeTitle, design: .rounded).weight(.bold))

      AeroStatusPill(text: isLobbyActive ? "ACTIVE" : "CLOSED", isActive: isLobbyActive)
        .accessibilityLabel(isLobbyActive ? "Status: Active" : "Status: Closed")

      Button(isRevealingInviteCode ? "Revealing..." : "Reveal invite code") {
        onRevealInviteCode()
      }
      .font(.footnote)
      .disabled(isRevealingInviteCode)

      if let revealedInviteCode {
        Text("Invite code: \(revealedInviteCode)")
          .font(.footnote.monospaced())
      }

      if let shareableInviteCode {
        ShareLink(
          item: LobbyInvite.shareMessage(lobbyName: lobbyName, inviteCode: shareableInviteCode)
        ) {
          Label("Share invite code", systemImage: "square.and.arrow.up")
        }
        .font(.footnote)
      }
    }
  }
}
