//
//  LobbyLoginView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//
import SwiftUI

struct LobbyLoginView: View {
  let onJoined: (_ destination: LobbyDestination) -> Void

  @Environment(\.dismiss) private var dismiss

  @State private var inviteCode: String = ""
  @State private var nickname: String = ""
  @State private var message: String = ""
  @State private var isLoading: Bool = false
  private let backendService = LobbyBackendService()

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Your Nickname", text: $nickname)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()

          if let nicknameLimitMessage {
            Text(nicknameLimitMessage)
              .font(.footnote)
              .foregroundStyle(AeroTheme.coral)
          }

          // Shown as typed, so a typo is seen before "Join" is tapped.
          TextField("Invite code", text: $inviteCode)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
        } header: {
          Text("Join Lobby")
        } footer: {
          Text("Ask the host for the invite code. Capital and small letters do not matter.")
        }
        .aeroRows()

        if !message.isEmpty {
          Section {
            Text(message)
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
          .aeroRows()
        }

        Section {
          HStack(spacing: 10) {
            Button("Cancel") {
              dismiss()
            }
            .buttonStyle(LiquidGlassButtonStyle())
            .foregroundStyle(.white)
            .disabled(isLoading)

            Button(isLoading ? "Joining..." : "Join") {
              Task { await joinLobby() }
            }
            .buttonStyle(AeroGlossButtonStyle())
            .disabled(
              isLoading || trimmedInviteCode.isEmpty || trimmedNickname.isEmpty || nicknameLimitMessage != nil
            )
          }
          .listRowInsets(EdgeInsets())
          .listRowBackground(Color.clear)
        }
      }
      // The same look as the hub and the lobby: rounded type, glass rows on
      // the Aero background.
      .fontDesign(.rounded)
      .scrollContentBackground(.hidden)
      .background {
        AeroBackground()
      }
      .navigationTitle("Join Lobby")
      .navigationBarTitleDisplayMode(.inline)
      .presentationDragIndicator(.visible)
      .onAppear {
        // Most people use the same nickname every time.
        nickname = LastNickname.prefill(current: nickname, saved: LastNickname.load())
      }
    }
  }

  private var trimmedInviteCode: String {
    inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var trimmedNickname: String {
    nickname.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// Why the nickname is too long, or nil when it fits.
  private var nicknameLimitMessage: String? {
    NameLimits.message(for: nickname, kind: .nickname)
  }

  @MainActor
  private func joinLobby() async {
    isLoading = true
    message = ""
    defer { isLoading = false }

    do {
      let destination = try await backendService.joinLobby(
        inviteCode: trimmedInviteCode,
        nickname: trimmedNickname
      )
      LastNickname.save(trimmedNickname)
      onJoined(destination)
      dismiss()
    } catch {
      message = UserFacingError.message(couldNot: "join the lobby", error: error)
    }
  }
}
