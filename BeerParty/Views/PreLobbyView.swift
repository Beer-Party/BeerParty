//
//  LobbyListView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//

import SwiftUI
import Supabase

struct PreLobbyView: View {
  @EnvironmentObject var authVM: AuthViewModel
  @Environment(\.scenePhase) private var scenePhase
  @State private var status: String = ""
  @State private var isLoadingLobbies: Bool = false
  @State private var lobbyLoadError: String = ""
  @State private var isShowingCreateLobby: Bool = false
  @State private var isShowingJoinLobby: Bool = false
  @State private var isShowingProfileEditor: Bool = false
  @State private var selectedLobby: LobbyDestination?
  @State private var memberLobbies: [LobbyListItem] = []
  @State private var profilePicURL: URL?
  @State private var currentUserID: UUID?
  // The signed-in user's own address, kept only to name the account in the
  // "Sign out?" question.
  @State private var currentUserEmail: String?
  @State private var isConfirmingSignOut: Bool = false
  // When the hub last started loading, for the reload on coming back to
  // the app (`HubReload`).
  @State private var lastLoadedAt: Date?

  private let imageService = ProfileImageService()

  var body: some View {
    NavigationStack {
      ZStack {
        AeroBackground()

        ScrollView {
          VStack(spacing: 14) {
            HStack(spacing: 12) {
              profileAvatar
                .frame(width: 44, height: 44)

              VStack(alignment: .leading, spacing: 2) {
                Text("Lobby Hub")
                  .font(.system(.title2, design: .rounded).weight(.bold))
                Text("Pick up where the party left off.")
                  .font(.footnote)
                  .foregroundStyle(.secondary)
              }

              Spacer()
            }
            .padding(14)
            .aeroCard()

            HStack(spacing: 10) {
              Button {
                isShowingJoinLobby = true
              } label: {
                Label("Join Lobby", systemImage: "person.2.fill")
                  .frame(maxWidth: .infinity)
              }
              .buttonStyle(AeroGlossButtonStyle())

              Button {
                isShowingCreateLobby = true
              } label: {
                Label("Make Lobby", systemImage: "sparkles")
                  .frame(maxWidth: .infinity)
              }
              .buttonStyle(LiquidGlassButtonStyle())
            }

            VStack(alignment: .leading, spacing: 10) {
              Text("Your Lobbies")
                .font(.system(.headline, design: .rounded))

              if isLoadingLobbies && memberLobbies.isEmpty {
                HStack {
                  ProgressView()
                  Text("Loading lobbies...")
                    .foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
              } else if memberLobbies.isEmpty {
                // Not while the list could not be loaded: the error line below
                // says so, and "no lobbies yet" would be a guess.
                if lobbyLoadError.isEmpty {
                  LobbyListEmptyState()
                }
              } else {
                ForEach(memberLobbies) { lobby in
                  Button {
                    selectedLobby = lobby.destination
                  } label: {
                    lobbyRow(lobby)
                  }
                  .buttonStyle(.plain)
                }
              }

              if !lobbyLoadError.isEmpty {
                Text(lobbyLoadError)
                  .font(.footnote)
                  .foregroundStyle(.secondary)
              }

              if !status.isEmpty {
                Text(status)
                  .font(.footnote)
                  .foregroundStyle(.secondary)
              }
            }
            .padding(14)
            .aeroCard()
          }
          .padding(.horizontal, 14)
          .padding(.vertical, 10)
        }
        .refreshable {
          // Own task: the reload changes view state, and SwiftUI can cancel the
          // refresh task (and the request with it) when the view updates.
          await Task { await loadInitialData() }.value
        }
      }
      .navigationTitle("Beer Party")
      .safeAreaInset(edge: .top) {
        if currentUserID != nil {
          HStack {
            Button {
              isShowingProfileEditor = true
            } label: {
              profileAvatar
                .frame(width: 32, height: 32)
            }
            .buttonStyle(.plain)

            Spacer()

            // Asks first: one slip of the thumb would otherwise end the
            // session and the Lock Screen buttons with it.
            Button("Sign Out") {
              isConfirmingSignOut = true
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)
            .confirmationDialog(
              "Sign out?",
              isPresented: $isConfirmingSignOut,
              titleVisibility: .visible
            ) {
              Button("Sign Out", role: .destructive) {
                Task { await signOut() }
              }
              Button("Cancel", role: .cancel) {}
            } message: {
              Text(SignedInAccount.line(email: currentUserEmail))
            }
          }
          .padding(.horizontal, 16)
          .padding(.top, 8)
          .padding(.bottom, 6)
          .background(.clear)
        }
      }
      .onAppear {
        Task { await loadInitialData() }
      }
      .onChange(of: scenePhase) { _, phase in
        // Back in the app, perhaps the next day: what the hub shows was
        // worked out at the last load. Not while a lobby is open on top;
        // the hub loads again when it reappears.
        guard phase == .active, selectedLobby == nil,
              HubReload.isDue(lastLoadedAt: lastLoadedAt, now: Date())
        else { return }
        Task { await loadInitialData() }
      }
      .sheet(isPresented: $isShowingCreateLobby) {
        MakeLobbyView { destination in
          status = "Lobby \(destination.lobbyName) created."
          selectedLobby = destination
          if let currentUserID {
            Task { await loadMemberLobbies(for: currentUserID) }
          }
        }
      }
      .sheet(isPresented: $isShowingJoinLobby) {
        LobbyLoginView { destination in
          status = "Joined lobby \(destination.lobbyName)."
          selectedLobby = destination
          if let currentUserID {
            Task { await loadMemberLobbies(for: currentUserID) }
          }
        }
      }
      .sheet(isPresented: $isShowingProfileEditor) {
        ProfileSetupView(isEditingExisting: true) {
          if let currentUserID {
            Task { await loadProfileSummary(for: currentUserID) }
          }
        }
      }
      .navigationDestination(item: $selectedLobby) { destination in
        LobbyView(
          lobbyID: destination.lobbyID,
          lobbyName: destination.lobbyName
        )
      }
    }
  }

  @ViewBuilder
  private func lobbyRow(_ lobby: LobbyListItem) -> some View {
    HStack(spacing: 12) {
      VStack(alignment: .leading, spacing: 3) {
        Text(lobby.destination.lobbyName)
          .font(.body.weight(.semibold))
          .foregroundStyle(lobby.isActive ? .primary : .secondary)

        if lobby.isActive {
          Label("\(lobby.memberCount) member\(lobby.memberCount == 1 ? "" : "s")", systemImage: "person.2.fill")
            .font(.caption)
            .foregroundStyle(.secondary)
        } else {
          Text("Past lobby")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }

      Spacer()

      if lobby.isActive {
        AeroStatusPill(text: "ACTIVE", isActive: true)
      } else {
        Text(formattedLobbyDate(lobby.createdAt))
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 10)
    .background(
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        // No outline: an open lobby is a pane of aqua light with a glow, a
        // past one a faint pane.
        .fill(
          lobby.isActive
            ? LinearGradient(
              colors: [AeroTheme.aqua.opacity(0.30), AeroTheme.sky.opacity(0.16)],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            )
            : LinearGradient(
              colors: [Color.white.opacity(0.07), Color.white.opacity(0.07)],
              startPoint: .top,
              endPoint: .bottom
            )
        )
        .shadow(color: lobby.isActive ? AeroTheme.aqua.opacity(0.30) : .clear, radius: lobby.isActive ? 10 : 0, x: 0, y: 0)
    )
  }

  private var profileAvatar: some View {
    Group {
      if let profilePicURL {
        AsyncImage(url: profilePicURL) { phase in
          switch phase {
          case .success(let image):
            image.resizable()
          default:
            Image(systemName: "person.crop.circle.fill")
              .resizable()
              .symbolRenderingMode(.hierarchical)
          }
        }
      } else {
        Image(systemName: "person.crop.circle.fill")
          .resizable()
          .symbolRenderingMode(.hierarchical)
      }
    }
    .scaledToFill()
    .frame(width: 32, height: 32)
    .clipShape(Circle())
  }

  @MainActor
  private func loadInitialData() async {
    lastLoadedAt = Date()
    do {
      let session = try await supabase.auth.session
      currentUserID = session.user.id
      currentUserEmail = session.user.email
      await loadProfileSummary(for: session.user.id)
      await loadMemberLobbies(for: session.user.id)
    } catch {
      // Without a connection the session cannot be renewed. That is not
      // "signed out": keep the user, the list and the photo, and say what
      // failed where a failed lobby request says it too (B39).
      let kept = HubFailedLoad.kept(shownUserID: currentUserID, signedInUserID: authVM.userId)
      currentUserID = kept.userID
      if !kept.keepsShownData {
        currentUserEmail = nil
        memberLobbies = []
        profilePicURL = nil
      }
      lobbyLoadError = UserFacingError.message(couldNot: "load your lobbies", error: error)
    }
  }

  @MainActor
  private func signOut() async {
    do {
      try await authVM.signOut()
    } catch {
      status = UserFacingError.message(couldNot: "sign out", error: error)
    }
  }

  @MainActor
  private func loadMemberLobbies(for userID: UUID) async {
    isLoadingLobbies = true
    defer { isLoadingLobbies = false }

    do {
      let memberships: [LobbyMembershipRow] = try await supabase
        .from("lobby_members")
        .select("lobby_id")
        .eq("user_id", value: userID)
        .execute()
        .value

      if memberships.isEmpty {
        memberLobbies = []
        lobbyLoadError = ""
        return
      }

      let lobbyIDs = memberships.map(\.lobbyID)
      let lobbies: [LobbyListSummaryRow] = try await supabase
        .from("lobbies")
        .select("id,name,is_active,created_at")
        .in("id", values: lobbyIDs)
        .execute()
        .value

      let now = Date()
      let createdAts = lobbies.map { parseLobbyTimestamp($0.createdAtRaw) }
      // After 24 hours the lobby is over, also while the database still
      // says "open" (only the host's phone can change that).
      let isOpen = lobbies.indices.map { index in
        LobbyExpiry.isOpen(
          isActiveInDatabase: lobbies[index].isActive,
          createdAt: createdAts[index],
          now: now
        )
      }

      // A count is shown for open lobbies only, so only their member rows
      // are asked for: usually one lobby, not every lobby the user was
      // ever in.
      let lobbyIDsToCount = HubMemberCounts.lobbyIDsToCount(
        lobbies.indices.map { HubMemberCounts.Lobby(id: lobbies[$0].id, isOpen: isOpen[$0]) }
      )
      var countsByLobbyID: [UUID: Int] = [:]
      if !lobbyIDsToCount.isEmpty {
        let memberRows: [LobbyMemberCountRow] = try await supabase
          .from("lobby_members")
          .select("lobby_id")
          .in("lobby_id", values: lobbyIDsToCount)
          .execute()
          .value
        countsByLobbyID = HubMemberCounts.counts(memberLobbyIDs: memberRows.map(\.lobbyID))
      }

      let loaded = lobbies.indices.map { index -> LobbyListItem in
        let lobby = lobbies[index]
        return LobbyListItem(
          destination: LobbyDestination(lobbyID: lobby.id, lobbyName: lobby.name),
          isActive: isOpen[index],
          memberCount: HubMemberCounts.shownCount(of: lobby.id, in: countsByLobbyID),
          createdAt: createdAts[index]
        )
      }
      memberLobbies = LobbyListItem.afterReload(shown: memberLobbies, loaded: loaded)
      lobbyLoadError = ""
    } catch {
      // Keep the rows already shown: one failed request should not empty the list.
      memberLobbies = LobbyListItem.afterReload(shown: memberLobbies, loaded: nil)
      lobbyLoadError = UserFacingError.message(couldNot: "load your lobbies", error: error)
    }
  }

  @MainActor
  private func loadProfileSummary(for userID: UUID) async {
    do {
      // Only the photo's path: the hub shows nothing else of the profile.
      // A plain list, not .single(): "no row" is then an empty answer and
      // not an error, so it can be told apart from a request that failed.
      let rows: [HubProfilePhotoRow] = try await supabase
        .from("profiles")
        .select(HubProfilePhoto.columns)
        .eq("id", value: userID)
        .limit(1)
        .execute()
        .value
      profilePicURL = imageService.publicImageURL(for: HubProfilePhoto.path(in: rows))
    } catch {
      // The request failed, which says nothing about the photo: the one
      // on screen stays, as the list of lobbies does.
    }
  }

  private func parseLobbyTimestamp(_ value: String?) -> Date? {
    value.flatMap { DatabaseTimestamp.date(from: $0) }
  }

  private func formattedLobbyDate(_ date: Date?) -> String {
    guard let date else { return "Unknown" }
    return date.formatted(.dateTime.day().month(.abbreviated))
  }
}

private struct LobbyListSummaryRow: Decodable {
  let id: UUID
  let name: String
  let isActive: Bool
  let createdAtRaw: String?

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case isActive = "is_active"
    case createdAtRaw = "created_at"
  }
}

private struct LobbyMemberCountRow: Decodable {
  let lobbyID: UUID

  enum CodingKeys: String, CodingKey {
    case lobbyID = "lobby_id"
  }
}
