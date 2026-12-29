//
//  MakeLobbyView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//
import SwiftUI
import Supabase

struct MakeLobbyView: View {
  let onCreated: (_ destination: LobbyDestination) -> Void

  @Environment(\.dismiss) private var dismiss

  @State private var lobbyName: String = ""
  // Starts with a code nobody can guess (S20); the host may type their own.
  @State private var inviteCode: String = InviteCodeSuggestion.make()
  @State private var nickname: String = ""
  @State private var message: String = ""
  @State private var isLoading: Bool = false
  private let backendService = LobbyBackendService()

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Lobby name", text: $lobbyName)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()

          TextField("Nickname", text: $nickname)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()

          // Shown as typed: the code is given to friends and is visible in the lobby.
          TextField("Invite code", text: $inviteCode)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()

          if let nameLimitMessage {
            Text(nameLimitMessage)
              .font(.footnote)
              .foregroundStyle(AeroTheme.coral)
          }
        } header: {
          Text("New Lobby")
        } footer: {
          Text(
            "Friends join with the invite code. A code nobody can guess keeps strangers out. "
              + "If you type your own, use at least 4 characters."
          )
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

            Button(isLoading ? "Creating..." : "Create") {
              Task { await createLobby() }
            }
            .buttonStyle(AeroGlossButtonStyle())
            .disabled(isLoading || !canSubmit)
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
      .navigationTitle("Make Lobby")
      .navigationBarTitleDisplayMode(.inline)
      .presentationDragIndicator(.visible)
      .onAppear {
        // Most people use the same nickname every time.
        nickname = LastNickname.prefill(current: nickname, saved: LastNickname.load())
      }
    }
  }

  private var canSubmit: Bool {
    !trimmedName.isEmpty && !trimmedNickname.isEmpty && trimmedInviteCode.count >= 4
      && nameLimitMessage == nil
  }

  /// Why the lobby name or the nickname is too long, or nil when both fit.
  private var nameLimitMessage: String? {
    let problems = [
      NameLimits.message(for: lobbyName, kind: .lobbyName),
      NameLimits.message(for: nickname, kind: .nickname)
    ].compactMap { $0 }
    return problems.isEmpty ? nil : problems.joined(separator: " ")
  }

  private var trimmedName: String {
    lobbyName.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var trimmedNickname: String {
    nickname.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var trimmedInviteCode: String {
    inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  @MainActor
  private func createLobby() async {
    isLoading = true
    message = ""
    defer { isLoading = false }

    do {
      let destination = try await backendService.createLobby(
        name: trimmedName,
        inviteCode: trimmedInviteCode,
        nickname: trimmedNickname
      )
      LastNickname.save(trimmedNickname)
      onCreated(destination)
      dismiss()
    } catch {
      message = UserFacingError.message(couldNot: "create the lobby", error: error)
    }
  }
}
