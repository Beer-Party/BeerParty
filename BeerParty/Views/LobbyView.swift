//
//  LobbyView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//
import SwiftUI
import Charts
import Combine
import MapKit
import CoreLocation

struct LobbyView: View {
  private enum BACTimeframe: String, CaseIterable, Identifiable {
    case past2Hours = "2h"
    case past5Hours = "5h"
    case all = "All"

    var id: Self { self }

    var label: String { rawValue }

    var duration: TimeInterval? {
      switch self {
      case .past2Hours:
        return 2 * 60 * 60
      case .past5Hours:
        return 5 * 60 * 60
      case .all:
        return nil
      }
    }
  }

  let lobbyID: UUID
  let lobbyName: String
  @Environment(\.dismiss) private var dismiss
  @Environment(\.scenePhase) private var scenePhase

  @State private var drinkDraft = DrinkDraft()
  @State private var statusMessage: String = ""
  @State private var isSubmitting: Bool = false
  @State private var isLoadingAnalytics: Bool = false
  @State private var now: Date = Date()
  @State private var members: [LobbyMemberData] = []
  @State private var drinks: [LobbyDrink] = []
  @State private var bacParamsByUserId: [UUID: LobbyBACParamsData] = [:]
  @State private var currentUserID: UUID?
  @State private var isLobbyActive: Bool = true
  @State private var lobbyCreatorID: UUID?
  @State private var lastBacSyncedAt: Date?
  @State private var lastBacSyncedValue: Double?
  @State private var lastDrinkCursor: Date?
  @State private var revealedInviteCode: String?
  @State private var shareableInviteCode: String?
  @State private var isRevealingInviteCode: Bool = false
  @State private var hideInviteCodeTask: Task<Void, Never>?
  @State private var isLifecycleActionLoading: Bool = false
  @State private var isDeleteArmed: Bool = false
  @State private var isCloseArmed: Bool = false
  @State private var clearDeleteArmTask: Task<Void, Never>?
  @State private var clearCloseArmTask: Task<Void, Never>?
  @State private var isLeaveArmed: Bool = false
  @State private var clearLeaveArmTask: Task<Void, Never>?
  @State private var mapPosition: MapCameraPosition = .region(
    MKCoordinateRegion(
      center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
      span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )
  )
  @State private var locationRows: [MemberLocationData] = []
  @State private var currentUserShareForeground = false
  @State private var currentUserShareBackground = false
  @State private var hasCenteredMap = false
  @State private var hasEndedLocationSharing = false
  // "Made it home" was sent with sharing on: no position is uploaded for the
  // rest of this visit to the lobby screen, unless the user switches sharing
  // off and on again. The saved profile setting is not changed.
  @State private var isSharingPausedAfterHome = false
  @State private var lastOwnLocationUploadAt: Date?
  @State private var reportsNextLocationFailure = false
  @State private var lockScreenAccessToken: String?
  @State private var lastCustomPreset: QuickAddDrinkPreset?
  @State private var isQuickAddWidgetEnabled = false
  @State private var shouldUseManualDrinkAsWidgetCustom = true
  @State private var selectedTimeframe: BACTimeframe = .all
  @State private var customVisibleDuration: TimeInterval?
  @State private var pinchStartDuration: TimeInterval?
  @State private var inspectedPoint: BACPoint?
  @State private var isInspectionActive = false
  @State private var isSendingMadeItHome = false
  /// True once the current user has sent "Made it home" in this lobby: found
  /// among the lobby's rows when the screen loads, or sent a moment ago.
  @State private var hasSentMadeItHome = false
  @State private var motionTargetText: String = ""
  @State private var motionDelayMinutes: Int = 15
  @State private var motions: [LobbyMotion] = []
  @State private var isCreatingMotion = false
  @State private var isRefreshingMotions = false
  @State private var motionVoteInFlightID: UUID?
  @State private var isPastMotionsExpanded = false
  @State private var selectedBuddyID: UUID?
  @State private var lobbyClosedAt: Date?
  @State private var isLobbyGone = false
  @State private var isShowingLobbyGoneAlert = false
  @State private var isDrinkHistoryExpanded = false
  @State private var editingDrink: LobbyDrink?
  @State private var editDraft = DrinkDraft()
  @State private var isSavingDrinkEdit = false
  @State private var drinkMutationInFlightID: UUID?
  @State private var bacSnapshotCache = BACSnapshotCache()
  // "Made it home", "lobby closed" and "motion due" as read so far, from the
  // prefixed rows in `drinks` and from `lobby_events` (see LobbyEventFeed).
  @State private var systemNotices: [LobbyNotice] = []
  @FocusState private var focusedDrinkInput: DrinkInputField?

  private let liveTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
  private let bacSyncTimer = Timer.publish(every: 300, on: .main, in: .common).autoconnect()
  private let locationRefreshTimer = Timer.publish(every: 20, on: .main, in: .common).autoconnect()
  private let drinkReloadTimer = Timer.publish(every: 120, on: .main, in: .common).autoconnect()
  private let backendCoordinator = LobbyViewBackendCoordinator()
  @StateObject private var locationTrackingService = LocationTrackingService()
  private let imageService = ProfileImageService()
  private let liveActivityService = LobbyLiveActivityService()
  private let quickAddColumns = [
    GridItem(.flexible(), spacing: 12),
    GridItem(.flexible(), spacing: 12)
  ]

  // Renders the lobby UI, including live BAC, chart, and drink entry controls.
  var body: some View {
    let snapshot = bacSnapshotCache.snapshot(
      members: members,
      drinks: drinks,
      paramsByUserId: bacParamsByUserId,
      at: now
    )
    let chartData = graphDisplayData(from: snapshot)
    let buddyCandidates = buddyCandidates(from: snapshot)
    let buddyComparison = buddyComparison(from: snapshot)

    ZStack(alignment: .top) {
      Form {
        Section {
          Color.clear
            .frame(height: 156)
            .listRowBackground(Color.clear)
        }

        Section {
          Text(lobbyName)
            .font(.system(.largeTitle, design: .rounded).weight(.bold))

          AeroStatusPill(text: isLobbyActive ? "ACTIVE" : "CLOSED", isActive: isLobbyActive)
            .accessibilityLabel(isLobbyActive ? "Status: Active" : "Status: Closed")

          Button(isRevealingInviteCode ? "Revealing..." : "Reveal invite code") {
            Task { await revealInviteCodeTemporarily() }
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
        .aeroRows()

        if let activeMotion {
          Section("Active Motion") {
            VStack(alignment: .leading, spacing: 10) {
              Text("Motion towards \(activeMotion.targetText) in \(activeMotion.delayMinutes) min")
                .font(.headline)
              Text("Proposed by \(activeMotion.proposerNickname)")
                .font(.footnote)
                .foregroundStyle(.secondary)
              Text("Voting closes \(activeMotion.votingClosesAt, style: .relative) or when all members vote.")
                .font(.footnote)
                .foregroundStyle(.secondary)
              Text("Aye: \(activeMotion.ayeCount) • Neigh: \(activeMotion.neighCount)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)

              if let currentUserID, activeMotion.votes.contains(where: { $0.userId == currentUserID }) {
                Text("You already voted.")
                  .font(.subheadline.weight(.semibold))
                  .foregroundStyle(AeroTheme.leaf)
              } else {
                HStack(spacing: 12) {
                  Button(motionVoteInFlightID == activeMotion.id ? "Voting..." : "Aye 🏴‍☠️") {
                    Task { await castMotionVote(motionID: activeMotion.id, vote: .aye) }
                  }
                  .buttonStyle(AeroGlossButtonStyle())
                  .disabled(motionVoteInFlightID != nil)

                  Button(motionVoteInFlightID == activeMotion.id ? "Voting..." : "Neigh 🐴") {
                    Task { await castMotionVote(motionID: activeMotion.id, vote: .neigh) }
                  }
                  .buttonStyle(LiquidGlassButtonStyle())
                  .disabled(motionVoteInFlightID != nil)
                }
              }
            }
            .padding(.vertical, 4)
          }
          .aeroRows()
        }

        LiveBACSection(
          isLoading: isLoadingAnalytics,
          rows: LiveBACRows.rows(
            current: snapshot.current,
            members: members,
            currentUserID: currentUserID
          )
        )
        .aeroRows()

        BuddySection(
          hasOtherMembers: snapshot.current.count > 1,
          candidates: buddyCandidates,
          selectedBuddyID: $selectedBuddyID,
          comparison: buddyComparison
        )
        .aeroRows()

        Section("Lobby Intoxication Graph") {
          if snapshot.points.isEmpty {
            Text("No drinks recorded yet.")
              .foregroundStyle(.secondary)
          } else {
            Picker("Timeframe", selection: $selectedTimeframe) {
              ForEach(BACTimeframe.allCases) { timeframe in
                Text(timeframe.label).tag(timeframe)
              }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedTimeframe) { _, _ in
              customVisibleDuration = nil
              inspectedPoint = nil
              isInspectionActive = false
            }

            Chart(chartData.points) { point in
              LineMark(
                x: .value("Time", point.time),
                y: .value("BAC", point.bac),
                series: .value("Member", point.userId.uuidString)
              )
              .interpolationMethod(.catmullRom)
              .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
              .foregroundStyle(by: .value("Member", point.label))

              if let rightLabelPoint = chartData.latestPointByMember[point.userId], rightLabelPoint.id == point.id {
                PointMark(
                  x: .value("Time", point.time),
                  y: .value("BAC", point.bac)
                )
                .foregroundStyle(by: .value("Member", point.label))
                .symbolSize(18)
                .annotation(position: .trailing, alignment: .leading) {
                  Text(point.label)
                    .font(.caption.bold())
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
              }

              if let inspectedPoint, inspectedPoint.id == point.id {
                PointMark(
                  x: .value("Time", point.time),
                  y: .value("BAC", point.bac)
                )
                .foregroundStyle(.primary)
                .symbol(.circle)
                .symbolSize(80)
              }
            }
            .chartXAxis {
              AxisMarks(values: .automatic(desiredCount: 5)) { value in
                AxisGridLine()
                  .foregroundStyle(AeroTheme.chartGrid)
                AxisTick()
                  .foregroundStyle(AeroTheme.chartGrid)
                AxisValueLabel(format: .dateTime.hour().minute(), centered: true)
                  .foregroundStyle(AeroTheme.chartLabel)
              }
            }
            .chartYAxis {
              AxisMarks(position: .leading) { _ in
                AxisGridLine()
                  .foregroundStyle(AeroTheme.chartGrid)
                AxisValueLabel()
                  .foregroundStyle(AeroTheme.chartLabel)
              }
            }
            .chartForegroundStyleScale(range: AeroTheme.chartPalette)
            .chartYScale(domain: 0...chartData.maxY)
            .chartXScale(domain: chartData.xDomain)
            .chartPlotStyle { plotArea in
              plotArea
                .padding(.trailing, 90)
                .background(AeroTheme.abyss.opacity(0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .chartOverlay { proxy in
              GeometryReader { geometry in
                Rectangle()
                  .fill(.clear)
                  .contentShape(Rectangle())
                  .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.25)
                      .sequenced(before: DragGesture(minimumDistance: 0))
                      .onChanged { value in
                        switch value {
                        case .first(true):
                          isInspectionActive = true
                        case .second(true, let drag):
                          guard let drag else { return }
                          isInspectionActive = true
                          updateInspectedPoint(
                            location: drag.location,
                            chartProxy: proxy,
                            geometry: geometry,
                            points: chartData.points,
                            maxY: chartData.maxY
                          )
                        default:
                          break
                        }
                      }
                      .onEnded { _ in
                        isInspectionActive = false
                        inspectedPoint = nil
                      }
                  )
                  .simultaneousGesture(
                    MagnificationGesture()
                      .onChanged { scale in
                        guard let baseDuration = chartData.baseDuration else { return }
                        if pinchStartDuration == nil {
                          pinchStartDuration = chartData.visibleDuration
                        }

                        guard let startDuration = pinchStartDuration else { return }
                        let clamped = max(20 * 60, min(baseDuration, startDuration / Double(scale)))
                        customVisibleDuration = clamped
                        inspectedPoint = nil
                        isInspectionActive = false
                      }
                      .onEnded { _ in
                        pinchStartDuration = nil
                      }
                  )
              }
            }
            .frame(height: 320)
            .padding(.vertical, 8)

            if isInspectionActive, let inspectedPoint {
              HStack {
                Text(inspectedPoint.label)
                  .font(.caption.bold())
                Spacer()
                Text("\(inspectedPoint.time, style: .time)")
                  .font(.caption)
                  .foregroundStyle(.secondary)
                Text("\(inspectedPoint.bac, specifier: "%.3f")‰")
                  .font(.caption.monospacedDigit())
              }
              .padding(.top, 4)
            }
          }
        }
        .aeroRows()

        Section("Member Map") {
          if scenePhase != .active {
            Text("Map pauses while app is in background.")
              .foregroundStyle(.secondary)
          } else if visibleLocationRows.isEmpty {
            Text("No live member locations yet.")
              .foregroundStyle(.secondary)
          } else {
            Map(position: $mapPosition) {
              ForEach(visibleLocationRows) { row in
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
                withAnimation { _ = frameVisibleMembers() }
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

          Toggle("Share my location in foreground", isOn: $currentUserShareForeground)
            .onChange(of: currentUserShareForeground) { _, _ in
              // Switching it by hand is the way to share again after "Made it home".
              isSharingPausedAfterHome = false
              Task { await updateLocationSharingPreference() }
            }

          if MadeItHomeSharing.showsPausedHint(
            wantsSharing: currentUserShareForeground,
            pausedAfterHome: isSharingPausedAfterHome
          ) {
            Text(MadeItHomeSharing.pausedHint)
              .font(.footnote)
              .foregroundStyle(.secondary)
          }

          Toggle("Share my location in background", isOn: $currentUserShareBackground)
            .disabled(!currentUserShareForeground)
            .onChange(of: currentUserShareBackground) { _, _ in
              Task { await updateLocationSharingPreference() }
            }

          if LocationTrackingPlan.needsSettingsHint(
            wantsTracking: currentUserShareForeground,
            status: locationTrackingService.authorizationStatus
          ) {
            Text(LocationTrackingPlan.settingsHint)
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
        }
        .aeroRows()

        if isLobbyActive {
          AddDrinkSection(
            draft: $drinkDraft,
            usesDrinkAsWidgetCustomButton: $shouldUseManualDrinkAsWidgetCustom,
            focusedField: $focusedDrinkInput,
            isSubmitting: isSubmitting,
            onAdd: { Task { await addManualDrink() } }
          )
          .aeroRows()

          QuickAddWidgetSection(
            isEnabled: $isQuickAddWidgetEnabled,
            customPreset: lastCustomPreset,
            onEnabledChange: { enabled in Task { await setQuickAddWidgetEnabled(enabled) } }
          )
          .aeroRows()
        }

        Section("Lobby Actions") {
          VStack(spacing: 16) {
            if hasSentMadeItHome {
              // Once is enough: every further send would announce it again on
              // every phone in the lobby.
              Label(MadeItHomeOnce.sentLine, systemImage: "checkmark.circle.fill")
                .font(.headline)
                .foregroundStyle(.green)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
            } else {
              actionGlassButton(
                title: isSendingMadeItHome ? "Sending..." : "Made it home",
                glow: .blue,
                disabled: isSendingMadeItHome || !canSendMadeItHome || currentUserNickname == nil
              ) {
                Task { await sendMadeItHome() }
              }
            }

            if currentUserIsCreator {
              if isLobbyActive {
                actionGlassButton(
                  title: isCloseArmed ? "Confirm Closing Time" : "Closing Time",
                  glow: .purple,
                  disabled: isLifecycleActionLoading || !isLobbyActive
                ) {
                  Task { await closeLobbyWithTwoStepConfirmation() }
                }
              }

              actionGlassButton(
                title: isDeleteArmed ? "Confirm Delete Lobby" : "Delete Lobby",
                glow: .red,
                disabled: isLifecycleActionLoading
              ) {
                Task { await deleteLobbyWithTwoStepConfirmation() }
              }
            } else {
              actionGlassButton(
                title: isLeaveArmed ? "Confirm Leave Lobby" : "Leave Lobby",
                glow: .orange,
                disabled: isLifecycleActionLoading
              ) {
                Task { await leaveLobbyWithTwoStepConfirmation() }
              }
            }
          }
          .listRowBackground(Color.clear)
        }

        MotionsSection(
          isLobbyActive: isLobbyActive,
          targetText: $motionTargetText,
          delayMinutes: $motionDelayMinutes,
          isCreating: isCreatingMotion,
          hasActiveMotion: activeMotion != nil,
          pastMotions: motions.filter { !$0.isActive },
          isPastExpanded: $isPastMotionsExpanded,
          onCreate: { Task { await createMotion() } }
        )
        .aeroRows()

        DrinkHistorySection(
          drinks: currentUserDrinkHistory,
          isExpanded: $isDrinkHistoryExpanded,
          busyDrinkID: drinkMutationInFlightID,
          canModify: { canModifyDrink($0) },
          onEdit: { beginEditingDrink($0) },
          onDelete: { drink in Task { await deleteDrink(drink) } }
        )
        .aeroRows()
      }
      // The whole screen in the rounded typeface, section headings included,
      // and the form's own grey background away so the glass rows lie on the
      // Aero background.
      .fontDesign(.rounded)
      .scrollContentBackground(.hidden)

      if isLobbyActive {
        LazyVGrid(columns: quickAddColumns, spacing: 8) {
          quickAddEmojiButton("🍺") {
            Task { await addDrink(name: "Beer", volumeMl: 330, abv: 5) }
          }
          .disabled(isSubmitting || !isLobbyActive)

          quickAddEmojiButton("🍷") {
            Task { await addDrink(name: "Wine", volumeMl: 150, abv: 12) }
          }
          .disabled(isSubmitting || !isLobbyActive)

          quickAddEmojiButton("🥃") {
            Task { await addDrink(name: "Shot", volumeMl: 44, abv: 40) }
          }
          .disabled(isSubmitting || !isLobbyActive)

          quickAddEmojiButton("💧") {
            Task { await addDrink(name: "Water", volumeMl: 250, abv: 0) }
          }
          .disabled(isSubmitting || !isLobbyActive)
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
        .background(Color.clear)
        .zIndex(3)
      }
    }
    .background {
      AeroBackground()
    }
    .navigationTitle("Lobby")
    .navigationBarTitleDisplayMode(.inline)
    .safeAreaInset(edge: .bottom) {
      // Fixed to the bottom of the screen, so it is seen wherever the form is
      // scrolled to. The form's content ends above it.
      // The animation is set here so that only the banner moves, not the form.
      VStack(spacing: 0) {
        if !statusMessage.isEmpty {
          LobbyStatusBanner(message: statusMessage) {
            statusMessage = ""
          }
          .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }
      .animation(.easeOut(duration: 0.2), value: statusMessage)
    }
    .task {
      await loadLobbyAnalytics()
    }
    .refreshable {
      await loadLobbyAnalytics()
    }
    .task {
      // Auth events include the hourly token refresh.
      for await token in backendCoordinator.accessTokenUpdates() {
        applyLockScreenAccessToken(token)
      }
    }
    .onReceive(liveTimer) { _ in
      Task { await refreshLockScreenAccessToken() }
    }
    .sheet(item: $editingDrink) { drink in
      DrinkEditSheet(
        draft: $editDraft,
        isSaving: isSavingDrinkEdit,
        canModify: canModifyDrink(drink),
        onCancel: { editingDrink = nil },
        onSave: { Task { await saveDrinkEdit(drink) } }
      )
    }
    .alert(LobbyOpenState.goneMessage, isPresented: $isShowingLobbyGoneAlert) {
      Button("OK") { dismiss() }
    }
    .scrollDismissesKeyboard(.interactively)
    .simultaneousGesture(
      TapGesture().onEnded {
        focusedDrinkInput = nil
      }
    )
    .onReceive(liveTimer) { latest in
      now = latest
      // A lobby that closed long ago is no longer asked for its status and
      // motions every 30 seconds; pull-to-refresh still reloads everything.
      let pollsStatusAndMotions = LobbyPolling.shouldPollStatusAndMotions(
        isLobbyActive: isLobbyActive,
        closedAt: lobbyClosedAt,
        hasMotionOpenForVoting: activeMotion != nil,
        now: latest
      )
      Task {
        if pollsStatusAndMotions {
          await refreshLobbyActivityStatus()
        }
        await refreshMembersIfNeeded()
        if pollsStatusAndMotions {
          await refreshMotionsIfNeeded()
        }
        if shouldContinueLiveUpdates {
          await refreshNewDrinksIfNeeded()
        } else {
          locationTrackingService.stopTracking()
        }
      }
    }
    .onReceive(bacSyncTimer) { latest in
      guard shouldContinueLiveUpdates else { return }
      Task { await syncCurrentUserBACIfNeeded(at: latest) }
    }
    .onReceive(locationRefreshTimer) { _ in
      guard shouldContinueLiveUpdates else {
        endLocationSharing()
        return
      }
      if isSharingPausedAfterHome {
        // Tries the clearing of the stored position again if it failed.
        endLocationSharing()
      }
      Task {
        await resendOwnLocationIfDue()
        await refreshMemberLocations()
      }
    }
    .onReceive(drinkReloadTimer) { _ in
      Task {
        await reloadAllDrinksIfNeeded()
        await reloadRosterIfChanged()
      }
    }
    .onChange(of: members.map(\.userId)) { _, ids in
      if let selectedBuddyID, !ids.contains(selectedBuddyID) {
        self.selectedBuddyID = nil
      }
    }
    .onDisappear {
      hideInviteCodeTask?.cancel()
      hideInviteCodeTask = nil
      clearDeleteArmTask?.cancel()
      clearDeleteArmTask = nil
      clearCloseArmTask?.cancel()
      clearCloseArmTask = nil
      clearLeaveArmTask?.cancel()
      clearLeaveArmTask = nil
      endLocationSharing()
    }
  }

  private var visibleLocationRows: [MemberLocationData] {
    let staleCutoff = Date().addingTimeInterval(-5 * 60)
    return locationRows.filter { $0.updatedAt >= staleCutoff }
  }

  private var currentUserNickname: String? {
    guard let currentUserID else { return nil }
    return members.first(where: { $0.userId == currentUserID })?.nickname
  }

  private var currentUserDrinkHistory: [LobbyDrink] {
    DrinkHistory.ownDrinks(in: drinks, userID: currentUserID)
  }

  private var currentUserIsCreator: Bool {
    guard let currentUserID else { return false }
    return lobbyCreatorID == currentUserID
  }

  private var activeMotion: LobbyMotion? {
    motions
      .filter { $0.isActive }
      .sorted { $0.createdAt > $1.createdAt }
      .first
  }

  private var shouldContinueLiveUpdates: Bool {
    LobbyPolling.liveUpdatesContinue(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: Date())
  }

  // Also after "Closing Time", for as long as the other phones still listen.
  private var canSendMadeItHome: Bool {
    MadeItHomeWindow.canSend(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: now)
  }

  private func canModifyDrink(_ drink: LobbyDrink) -> Bool {
    DrinkHistory.canModify(drink, currentUserID: currentUserID, isLobbyActive: isLobbyActive, now: now)
  }

  private func quickAddEmojiButton(_ emoji: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(emoji)
        .font(.system(size: 34))
        .frame(maxWidth: .infinity)
        .frame(height: 60)
    }
    .buttonStyle(GlassButtonStyle())
    .shadow(color: AeroTheme.aqua.opacity(0.25), radius: 8, x: 0, y: 3)
  }

  private func actionGlassButton(
    title: String,
    glow: Color,
    disabled: Bool,
    action: @escaping () -> Void
  ) -> some View {
    // Glass tinted with the action's colour; the text stays white so it reads
    // on every tint.
    Button(action: action) {
      Text(title)
        .font(.system(.headline, design: .rounded))
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 56)
    }
    .buttonStyle(LiquidGlassButtonStyle())
    .background(glow.opacity(0.30), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    .padding(.horizontal, 18)
    .shadow(color: glow.opacity(0.40), radius: 8, x: 0, y: 0)
    .opacity(disabled ? 0.45 : 1)
    .disabled(disabled)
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

  @MainActor
  // Validates manual inputs and forwards them to the shared add-drink flow.
  private func addManualDrink() async {
    guard let parsedVolumeMl = drinkDraft.volumeMl, let parsedAbv = drinkDraft.abv else { return }
    // Read the name before adding: addDrink empties the form when it succeeds.
    let drinkName = drinkDraft.trimmedName
    let consumedAt = DrinkTime.consumedAt(minutesAgo: drinkDraft.minutesAgo, now: Date())
    let didInsert = await addDrink(
      name: drinkName,
      volumeMl: parsedVolumeMl,
      abv: parsedAbv,
      consumedAt: consumedAt
    )
    guard didInsert, shouldUseManualDrinkAsWidgetCustom,
          let customPreset = QuickAddDrinkPreset.custom(name: drinkName, volumeMl: parsedVolumeMl, abv: parsedAbv)
    else { return }
    lastCustomPreset = customPreset
    liveActivityService.saveCustomPreset(customPreset, lobbyID: lobbyID)
    syncLiveActivityContext()
  }

  private func beginEditingDrink(_ drink: LobbyDrink) {
    editDraft = DrinkDraft(editing: drink)
    editingDrink = drink
  }

  @MainActor
  private func saveDrinkEdit(_ drink: LobbyDrink) async {
    guard canModifyDrink(drink) else {
      statusMessage = "Drinks can only be edited within 15 minutes of being added."
      editingDrink = nil
      return
    }
    guard let parsedEditVolumeMl = editDraft.volumeMl, let parsedEditAbv = editDraft.abv else { return }

    isSavingDrinkEdit = true
    statusMessage = ""
    defer { isSavingDrinkEdit = false }

    do {
      let updatedDrink = try await backendCoordinator.updateDrink(
        lobbyID: lobbyID,
        drinkID: drink.id,
        name: editDraft.trimmedName,
        volumeMl: parsedEditVolumeMl,
        abv: parsedEditAbv
      )

      if let index = drinks.firstIndex(where: { $0.id == updatedDrink.id }) {
        drinks[index] = updatedDrink
        drinks.sort { $0.consumedAt < $1.consumedAt }
      }

      editingDrink = nil
      statusMessage = "Updated \(updatedDrink.name)."
      await syncCurrentUserBACIfNeeded(at: Date(), force: true)
      syncLiveActivityContext()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "update the drink", error: error)
    }
  }

  @MainActor
  private func deleteDrink(_ drink: LobbyDrink) async {
    guard canModifyDrink(drink) else {
      statusMessage = "Drinks can only be deleted within 15 minutes of being added."
      return
    }

    drinkMutationInFlightID = drink.id
    statusMessage = ""
    defer { drinkMutationInFlightID = nil }

    do {
      try await backendCoordinator.deleteDrink(lobbyID: lobbyID, drinkID: drink.id)
      drinks.removeAll { $0.id == drink.id }
      statusMessage = "Deleted \(drink.name)."
      await syncCurrentUserBACIfNeeded(at: Date(), force: true)
      syncLiveActivityContext()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "delete the drink", error: error)
    }
  }

  @MainActor
  // Inserts a drink via the backend service and refreshes local state/sync.
  // `consumedAt` is set only by the form's "When" choice; nil means now.
  private func addDrink(
    name: String,
    volumeMl volumeMlValue: Double,
    abv abvValue: Double,
    consumedAt: Date? = nil
  ) async -> Bool {
    guard isLobbyActive else {
      statusMessage = "This lobby is closed. Drinks can no longer be added."
      return false
    }

    isSubmitting = true
    statusMessage = ""
    defer { isSubmitting = false }

    do {
      let insertedDrink = try await backendCoordinator.insertDrink(
        lobbyID: lobbyID,
        name: name,
        volumeMl: volumeMlValue,
        abv: abvValue,
        consumedAt: consumedAt
      )
      currentUserID = insertedDrink.userId

      drinks.append(insertedDrink)
      drinks.sort { $0.consumedAt < $1.consumedAt }
      lastDrinkCursor = drinks.map(\.consumedAt).max()

      if name == drinkDraft.trimmedName {
        drinkDraft = DrinkDraft()
      }
      statusMessage = "Added \(name)."
      // The BAC as it is now, also when the drink was placed in the past.
      await syncCurrentUserBACIfNeeded(at: max(insertedDrink.consumedAt, Date()), force: true)
      syncLiveActivityContext()
      return true
    } catch {
      if LobbyLifecycleError.meansLobbyIsGone(error) {
        handleLobbyGone()
        return false
      }
      statusMessage = UserFacingError.message(couldNot: "add the drink", error: error)
      return false
    }
  }

  @MainActor
  private func sendMadeItHome() async {
    guard let currentUserNickname else {
      statusMessage = "Could not determine your nickname."
      return
    }
    guard !hasSentMadeItHome, !isSendingMadeItHome else { return }
    guard MadeItHomeWindow.canSend(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: Date()) else {
      statusMessage = MadeItHomeWindow.closedMessage
      return
    }

    isSendingMadeItHome = true
    defer { isSendingMadeItHome = false }

    do {
      try await backendCoordinator.sendMadeItHome(
        lobbyID: lobbyID,
        nickname: currentUserNickname,
        closedAt: lobbyClosedAt
      )
      hasSentMadeItHome = true
      // Friends want to know that someone arrived, not where they live: stop
      // uploading the position and remove the stored one.
      let endsSharing = MadeItHomeSharing.endsSharing(
        wantsSharing: currentUserShareForeground,
        pausedAfterHome: isSharingPausedAfterHome
      )
      if endsSharing {
        isSharingPausedAfterHome = true
        endLocationSharing()
        // The own pin goes at once; the other phones drop it at their next
        // 20-second refresh.
        locationRows.removeAll { $0.userId == currentUserID }
      }
      statusMessage = MadeItHomeSharing.confirmation(
        nickname: currentUserNickname,
        endedSharing: endsSharing
      )
    } catch {
      statusMessage = UserFacingError.message(couldNot: "send your made-it-home update", error: error)
    }
  }

  @MainActor
  // Loads lobby members, drinks, and BAC parameters used for local BAC calculations.
  private func loadLobbyAnalytics() async {
    isLoadingAnalytics = true
    defer { isLoadingAnalytics = false }

    do {
      let (meta, payload) = try await backendCoordinator.loadLobbyAnalytics(lobbyID: lobbyID)
      let lobbyEvents = await fetchLobbyEventsQuietly(after: nil)
      isLobbyActive = meta.isActive
      lobbyCreatorID = meta.createdBy
      currentUserID = payload.currentUserID
      // Never back to false here: a reload that started before a send finished
      // does not have the new row yet.
      hasSentMadeItHome = hasSentMadeItHome
        || MadeItHomeOnce.hasSent(in: payload.drinks, userID: payload.currentUserID)
      if let authContext = try? await backendCoordinator.currentSessionAuthContext() {
        lockScreenAccessToken = authContext.accessToken
      }
      loadQuickAddWidgetState()
      members = payload.members
      // Everything that has happened so far is known from here on and is not
      // announced; only what the polls bring later is.
      systemNotices = LobbyEventFeed.merge(
        known: [],
        incoming: LobbyEventFeed.notices(fromDrinkRows: payload.drinks)
          + LobbyEventFeed.notices(fromEvents: lobbyEvents)
      ).all
      lobbyClosedAt = LobbyEventFeed.closedAt(in: systemNotices)
      drinks = payload.drinks.filter { !isSystemEvent($0) }
      bacParamsByUserId = payload.bacParamsByUserId
      lastDrinkCursor = payload.drinks.map(\.consumedAt).max() ?? Date()
      now = Date()
      if !isLobbyActive {
        statusMessage = "Lobby closed. Drinking is disabled."
      }
      await syncCurrentUserBACIfNeeded(at: now, force: true)
      await loadLocationExperience()
      await refreshMotionsIfNeeded(force: true)
      syncLiveActivityContext()
    } catch {
      if LobbyLifecycleError.meansLobbyIsGone(error) {
        handleLobbyGone()
        return
      }
      statusMessage = UserFacingError.message(couldNot: "load the lobby", error: error)
    }
  }

  // Picks up members who joined or left since the last full load, and members
  // whose BAC values were not there yet. Changed nicknames and values of the
  // same members come with the slower reload below.
  @MainActor
  private func refreshMembersIfNeeded() async {
    guard shouldContinueLiveUpdates else { return }
    do {
      let latestMemberIDs = try await backendCoordinator.fetchLobbyMemberIDs(lobbyID: lobbyID)
      guard LobbyRoster.needsReload(
        shownMemberIDs: members.map(\.userId),
        latestMemberIDs: latestMemberIDs
      ) || LobbyRoster.hasMemberWithoutBACValues(
        memberIDs: latestMemberIDs,
        paramsByUserId: bacParamsByUserId
      ) else { return }

      await reloadRosterIfChanged()
    } catch {
      // Ignore periodic refresh failures; manual refresh still reloads everything.
    }
  }

  // Every two minutes, and when the check above asks for it: reloads members and
  // BAC values, so a member's new weight or nickname reaches this phone. The
  // screen is only updated when something differs.
  @MainActor
  private func reloadRosterIfChanged() async {
    guard shouldContinueLiveUpdates else { return }
    do {
      let roster = try await backendCoordinator.fetchLobbyRoster(lobbyID: lobbyID)
      guard LobbyRoster.differs(
        shownMembers: members,
        shownParamsByUserId: bacParamsByUserId,
        latest: roster
      ) else { return }
      members = roster.members
      bacParamsByUserId = roster.bacParamsByUserId
    } catch {
      // Ignore periodic refresh failures; manual refresh still reloads everything.
    }
  }

  // Pulls only new drinks since the last cursor to keep the graph fresh cheaply.
  private func refreshNewDrinksIfNeeded() async {
    guard shouldContinueLiveUpdates else {
      locationTrackingService.stopTracking()
      return
    }
    guard let cursor = lastDrinkCursor else { return }
    do {
      let newDrinks = try await backendCoordinator.fetchNewDrinks(lobbyID: lobbyID, after: cursor)
      // "Made it home", "lobby closed" and "motion due" arrive as prefixed rows
      // among the drinks (from every app version) and as rows in `lobby_events`
      // (from this version on). LobbyEventFeed sees to it that each is
      // announced once.
      let newEvents = await fetchLobbyEventsQuietly(
        after: LobbyEventFeed.eventCursor(in: systemNotices)
      )
      announceNewSystemNotices(
        LobbyEventFeed.notices(fromDrinkRows: newDrinks)
          + LobbyEventFeed.notices(fromEvents: newEvents)
      )
      guard !newDrinks.isEmpty else { return }

      // The full reload may already have delivered some of these.
      let consumableDrinks = DrinkListReload.drinksNotShown(
        newDrinks.filter { !isSystemEvent($0) },
        shown: drinks
      )
      if !consumableDrinks.isEmpty {
        drinks.append(contentsOf: consumableDrinks)
        drinks.sort { $0.consumedAt < $1.consumedAt }
      }
      lastDrinkCursor = newDrinks.map(\.consumedAt).max()
    } catch {
      // Ignore periodic refresh failures; manual refresh still reloads everything.
    }
  }

  // A timed background read: when it fails (no signal, or a database that
  // does not have the table), the screen goes on with the prefixed rows alone
  // and says nothing.
  private func fetchLobbyEventsQuietly(after cursor: Date?) async -> [LobbyEventRecord] {
    (try? await backendCoordinator.fetchLobbyEvents(lobbyID: lobbyID, after: cursor)) ?? []
  }

  // Remembers the notices and says the one thing worth saying about the new
  // ones. Nicknames and destinations come from what is loaded on this screen.
  private func announceNewSystemNotices(_ incoming: [LobbyNotice]) {
    guard !incoming.isEmpty else { return }
    let merged = LobbyEventFeed.merge(known: systemNotices, incoming: incoming)
    systemNotices = merged.all

    let announcement = LobbyEventFeed.announcement(
      for: merged.fresh,
      nickname: { userID in members.first { $0.userId == userID }?.nickname },
      motionTarget: { motionID in motions.first { $0.id == motionID }?.targetText }
    )
    switch announcement {
    case .lobbyClosed(let closedAt)?:
      lobbyClosedAt = closedAt
      isLobbyActive = false
      statusMessage = "Lobby closed. Live BAC and location updates end in 5 hours."
    case .motionDue(let target)?:
      statusMessage = "Motion time: Head towards \(target)."
    case .madeItHome(let nickname)?:
      statusMessage = "\(nickname) is safely at the fortress of dreams."
    case nil:
      break
    }
  }

  private var isDrinkMutationInFlight: Bool {
    isSubmitting || isSavingDrinkEdit || drinkMutationInFlightID != nil
  }

  // Every two minutes: reloads the whole drink list, so other members' edits and
  // deletions, and drinks the cursor above skipped, reach this phone as well.
  @MainActor
  private func reloadAllDrinksIfNeeded() async {
    guard shouldContinueLiveUpdates, !isDrinkMutationInFlight else { return }
    let shownBefore = drinks
    do {
      let fetched = try await backendCoordinator.fetchAllDrinks(lobbyID: lobbyID)
      guard !isDrinkMutationInFlight else { return }
      guard let reloaded = DrinkListReload.reloadedList(
        shownBefore: shownBefore,
        shownNow: drinks,
        fetched: fetched.filter { !isSystemEvent($0) }
      ) else { return }
      drinks = reloaded
    } catch {
      // Ignore periodic refresh failures; manual refresh still reloads everything.
    }
  }

  @MainActor
  private func refreshLobbyActivityStatus() async {
    guard !isLobbyGone else { return }
    do {
      let meta = try await backendCoordinator.refreshLobbyMeta(lobbyID: lobbyID)
      lobbyCreatorID = meta.createdBy
      let wasActive = isLobbyActive
      isLobbyActive = meta.isActive
      if wasActive && !meta.isActive {
        if lobbyClosedAt == nil {
          lobbyClosedAt = Date()
        }
        isCloseArmed = false
        clearCloseArmTask?.cancel()
        clearCloseArmTask = nil
        liveActivityService.endContext()
        isQuickAddWidgetEnabled = false
        statusMessage = "Lobby closed. Drinking is disabled."
      }
    } catch {
      if LobbyLifecycleError.meansLobbyIsGone(error) {
        handleLobbyGone()
      }
      // Any other failure is passing: keep the screen as it is.
    }
  }

  // The host deleted the lobby while this phone had it open. Nothing here can
  // work any more: end quick add and location sharing, say so, and go back to
  // the hub when the message is confirmed.
  @MainActor
  private func handleLobbyGone() {
    // While this phone is deleting or leaving the lobby itself, that action
    // closes the screen.
    guard !isLobbyGone, !isLifecycleActionLoading else { return }
    isLobbyGone = true
    isLobbyActive = false
    // Only when the Lock Screen buttons belong to this lobby, not to another one.
    if liveActivityService.activeContext()?.lobbyID == lobbyID {
      liveActivityService.endContext()
    }
    isQuickAddWidgetEnabled = false
    endLocationSharing()
    editingDrink = nil
    focusedDrinkInput = nil
    isShowingLobbyGoneAlert = true
  }

  // The parsing of system-event rows lives in LobbySystemEvent.
  private func isSystemEvent(_ drink: LobbyDrink) -> Bool {
    LobbySystemEvent.isSystemEvent(drink)
  }

  private func madeItHomeNickname(from drink: LobbyDrink) -> String? {
    LobbySystemEvent.madeItHomeNickname(from: drink)
  }

  private func closedAtTime(from drink: LobbyDrink) -> Date? {
    LobbySystemEvent.closedAtTime(from: drink)
  }

  private func motionArrivalTarget(from drink: LobbyDrink) -> String? {
    LobbySystemEvent.motionArrivalTarget(from: drink)
  }

  @MainActor
  private func createMotion() async {
    guard isLobbyActive else {
      statusMessage = "Lobby is closed. Cannot create motions."
      return
    }
    guard activeMotion == nil else {
      statusMessage = "There is already an active motion."
      return
    }
    guard let currentUserNickname else {
      statusMessage = "Could not determine your nickname."
      return
    }
    let target = motionTargetText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !target.isEmpty else { return }

    isCreatingMotion = true
    defer { isCreatingMotion = false }

    do {
      _ = try await backendCoordinator.createMotion(
        lobbyID: lobbyID,
        targetText: target,
        delayMinutes: motionDelayMinutes,
        proposerNickname: currentUserNickname
      )
      motionTargetText = ""
      statusMessage = "Motion opened for voting."
      await refreshMotionsIfNeeded(force: true)
    } catch {
      statusMessage = UserFacingError.message(couldNot: "create the motion", error: error)
    }
  }

  @MainActor
  private func castMotionVote(motionID: UUID, vote: MotionVoteChoice) async {
    motionVoteInFlightID = motionID
    defer { motionVoteInFlightID = nil }
    do {
      try await backendCoordinator.castMotionVote(
        lobbyID: lobbyID,
        motionID: motionID,
        vote: vote
      )
      statusMessage = vote == .aye ? "Aye vote submitted." : "Neigh vote submitted."
      await refreshMotionsIfNeeded(force: true)
    } catch {
      statusMessage = UserFacingError.message(couldNot: "submit your vote", error: error)
    }
  }

  @MainActor
  private func refreshMotionsIfNeeded(force: Bool = false) async {
    guard !isRefreshingMotions || force else { return }
    isRefreshingMotions = true
    defer { isRefreshingMotions = false }

    do {
      let fetched = try await backendCoordinator.fetchMotions(lobbyID: lobbyID)
      motions = fetched
      await resolveAndNotifyMotionsIfNeeded(from: fetched)
      syncLiveActivityContext()
    } catch {
      // Ignore transient failures.
    }
  }

  @MainActor
  private func resolveAndNotifyMotionsIfNeeded(from allMotions: [LobbyMotion]) async {
    let now = Date()

    // The database decides the result, not this phone: it counts the votes and
    // the members itself. This phone only says "have a look" when one of the
    // motions it just read seems due. A failure is not shown; the next refresh
    // asks again.
    var closedByServer: Int?
    if MotionServerClosing.shouldAskServer(motions: allMotions, memberCount: members.count, now: now) {
      closedByServer = try? await backendCoordinator.closeExpiredMotions(lobbyID: lobbyID)
    }

    // Only a motion closed just now changes what the server holds, so only
    // then are the motions read again (for the result, which the announcement
    // below needs). On nearly every refresh nothing was closed.
    var latest = allMotions
    if MotionServerClosing.shouldFetchAgain(closedByServer: closedByServer) {
      latest = (try? await backendCoordinator.fetchMotions(lobbyID: lobbyID)) ?? allMotions
      motions = latest
    }

    for motion in latest where !motion.isActive {
      guard MotionTally.shouldAnnounceArrival(
        passed: motion.passed,
        targetAt: motion.targetAt,
        notifiedAt: motion.notifiedAt,
        now: now
      ) else { continue }
      let didNotify = (try? await backendCoordinator.notifyMotionArrivalIfNeeded(
        lobbyID: lobbyID,
        motionID: motion.id,
        targetText: motion.targetText
      )) ?? false
      if didNotify {
        statusMessage = "Motion time: Head towards \(motion.targetText)."
      }
    }
  }

  private func buddyCandidates(from snapshot: BacSnapshot) -> [MemberBACSnapshot] {
    guard let currentUserID else { return [] }
    return snapshot.current.filter { $0.userId != currentUserID }
  }

  private func buddyComparison(from snapshot: BacSnapshot) -> BuddyComparisonData? {
    guard let currentUserID else { return nil }
    return BuddyComparison.compare(
      current: snapshot.current,
      currentUserID: currentUserID,
      buddyID: selectedBuddyID,
      currentUserParams: bacParamsByUserId[currentUserID]
    )
  }

  private func graphDisplayData(from snapshot: BacSnapshot) -> BacGraphDisplayData {
    BACGraphWindow.displayData(
      snapshot: snapshot,
      now: now,
      timeframeDuration: selectedTimeframe.duration,
      customVisibleDuration: customVisibleDuration
    )
  }

  private func updateInspectedPoint(
    location: CGPoint,
    chartProxy: ChartProxy,
    geometry: GeometryProxy,
    points: [BACPoint],
    maxY: Double
  ) {
    guard !points.isEmpty else {
      inspectedPoint = nil
      return
    }

    guard let plotFrame = chartProxy.plotFrame else {
      inspectedPoint = nil
      return
    }

    let plotRect = geometry[plotFrame]
    guard plotRect.contains(location) else {
      inspectedPoint = nil
      return
    }

    let xPosition = location.x - plotRect.origin.x
    let yPosition = location.y - plotRect.origin.y
    guard let hoveredTime: Date = chartProxy.value(atX: xPosition, as: Date.self) else {
      inspectedPoint = nil
      return
    }
    let hoveredBAC: Double? = chartProxy.value(atY: yPosition, as: Double.self)

    inspectedPoint = BACGraphInspection.nearestPoint(
      in: points,
      hoveredTime: hoveredTime,
      hoveredBAC: hoveredBAC,
      maxY: maxY
    )
  }

  @MainActor
  private func loadLocationExperience() async {
    guard let currentUserID else { return }

    let settings = await backendCoordinator.fetchLocationSharingSettings(userID: currentUserID)
    currentUserShareForeground = settings.shareForeground
    currentUserShareBackground = settings.shareBackground

    locationTrackingService.onLocationUpdate = { location in
      Task { await handleOwnLocationUpdate(location) }
    }

    refreshLocationTrackingState()
    await refreshMemberLocations()
  }

  @MainActor
  private func refreshLocationTrackingState() {
    guard shouldContinueLiveUpdates else {
      endLocationSharing()
      return
    }

    // Also reached by pull-to-refresh, which must not start sharing again.
    guard !isSharingPausedAfterHome else {
      endLocationSharing()
      return
    }

    if currentUserShareForeground {
      hasEndedLocationSharing = false
      locationTrackingService.startTracking(allowsBackground: currentUserShareBackground)
    } else {
      locationTrackingService.stopTracking()
      if let currentUserID {
        Task {
          try? await backendCoordinator.clearMemberLocation(lobbyID: lobbyID, userID: currentUserID)
          await refreshMemberLocations()
        }
      }
    }
  }

  // Stops tracking and removes this user's stored coordinates, so the last known
  // position is not kept once the user leaves the lobby view or the lobby's
  // 5-hour tail ends. Safe to call repeatedly: it clears once per sharing session.
  @MainActor
  private func endLocationSharing() {
    locationTrackingService.stopTracking()
    guard !hasEndedLocationSharing, let currentUserID else { return }
    hasEndedLocationSharing = true

    Task {
      do {
        try await backendCoordinator.clearMemberLocation(lobbyID: lobbyID, userID: currentUserID)
      } catch {
        // Let the next timer tick try again while the view is still on screen.
        hasEndedLocationSharing = false
      }
    }
  }

  @MainActor
  private func updateLocationSharingPreference() async {
    if !currentUserShareForeground {
      currentUserShareBackground = false
    }

    guard let userID = currentUserID else { return }
    do {
      try await backendCoordinator.saveLocationSharingPreference(
        userID: userID,
        shareForeground: currentUserShareForeground,
        shareBackground: currentUserShareForeground && currentUserShareBackground
      )
      // The first upload after this may say that it failed; later ones do not.
      reportsNextLocationFailure = currentUserShareForeground
      refreshLocationTrackingState()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "save your location setting", error: error)
    }
  }

  @MainActor
  private func handleOwnLocationUpdate(_ location: CLLocation, isResend: Bool = false) async {
    guard currentUserShareForeground, !hasEndedLocationSharing, !isSharingPausedAfterHome,
          shouldContinueLiveUpdates else { return }
    guard let currentUserID else { return }

    // New positions keep coming while walking. Without signal each one fails,
    // so only the first upload after sharing was switched on reports it.
    let origin = LobbyWriteOrigin.ofLocationUpload(
      sharingJustSwitchedOn: reportsNextLocationFailure,
      isResend: isResend
    )
    reportsNextLocationFailure = false

    do {
      let uploadedAt = Date()
      try await backendCoordinator.upsertMemberLocation(
        lobbyID: lobbyID,
        userID: currentUserID,
        lat: location.coordinate.latitude,
        lng: location.coordinate.longitude,
        timestamp: uploadedAt
      )
      lastOwnLocationUploadAt = uploadedAt
      await refreshMemberLocations()
    } catch {
      if origin.reportsFailure {
        statusMessage = UserFacingError.message(couldNot: "share your location", error: error)
      }
    }
  }

  // iOS reports a position only after 25 metres of movement, and the map hides
  // pins older than five minutes. Sends the last known position again so a
  // member who stays in one place stays on the map. A failed send is tried
  // again on the next timer tick.
  @MainActor
  private func resendOwnLocationIfDue() async {
    let lastLocation = locationTrackingService.lastLocation
    guard LocationResend.isDue(
      isSharing: currentUserShareForeground && !hasEndedLocationSharing
        && !isSharingPausedAfterHome && shouldContinueLiveUpdates,
      hasLocation: lastLocation != nil,
      lastUploadAt: lastOwnLocationUploadAt,
      now: Date()
    ), let lastLocation else { return }

    await handleOwnLocationUpdate(lastLocation, isResend: true)
  }

  @MainActor
  private func refreshMemberLocations() async {
    do {
      let rows = try await backendCoordinator.fetchMemberLocations(lobbyID: lobbyID)
      locationRows = rows

      if !hasCenteredMap, frameVisibleMembers() {
        hasCenteredMap = true
      }
    } catch {
      // Ignore transient map refresh failures.
    }
  }

  // Moves the map so every member with a fresh location is in view. Returns false
  // when nobody is sharing a location yet.
  @MainActor
  private func frameVisibleMembers() -> Bool {
    let coordinates = visibleLocationRows.map {
      CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lng)
    }
    guard let region = MemberMapFraming.region(for: coordinates) else { return false }
    mapPosition = .region(region)
    return true
  }

  @MainActor
  private func loadQuickAddWidgetState() {
    if let savedCustomPreset = liveActivityService.savedCustomPreset(lobbyID: lobbyID) {
      lastCustomPreset = savedCustomPreset
    }

    guard let activeContext = liveActivityService.activeContext(),
          activeContext.lobbyID == lobbyID else {
      isQuickAddWidgetEnabled = false
      return
    }

    guard isLobbyActive else {
      isQuickAddWidgetEnabled = false
      liveActivityService.endContext()
      return
    }

    isQuickAddWidgetEnabled = true
    if lastCustomPreset == nil {
      lastCustomPreset = activeContext.lastCustomPreset
    }
  }

  @MainActor
  private func setQuickAddWidgetEnabled(_ enabled: Bool) async {
    guard enabled else {
      liveActivityService.endContext()
      statusMessage = "Widget quick add deactivated."
      return
    }

    guard isLobbyActive else {
      isQuickAddWidgetEnabled = false
      liveActivityService.endContext()
      statusMessage = "This lobby is closed. Widget quick add is unavailable."
      return
    }

    if lockScreenAccessToken == nil,
       let authContext = try? await backendCoordinator.currentSessionAuthContext()
    {
      currentUserID = authContext.userID
      lockScreenAccessToken = authContext.accessToken
    }

    guard currentUserID != nil, lockScreenAccessToken != nil else {
      isQuickAddWidgetEnabled = false
      statusMessage = "Could not activate widget quick add. Please sign in again."
      return
    }

    syncLiveActivityContext()
    statusMessage = "Widget quick add activated."
  }

  private func syncLiveActivityContext() {
    guard isQuickAddWidgetEnabled, isLobbyActive else { return }
    guard let userID = currentUserID, let token = lockScreenAccessToken else { return }
    let pendingMotion = activeMotion
    let shouldShowPendingVote: Bool
    if let pendingMotion {
      shouldShowPendingVote = !pendingMotion.votes.contains(where: { $0.userId == userID })
    } else {
      shouldShowPendingVote = false
    }

    liveActivityService.updateContext(
      lobbyID: lobbyID,
      lobbyName: lobbyName,
      userID: userID,
      accessToken: token,
      lastCustomPreset: lastCustomPreset,
      activeMotionID: pendingMotion?.id,
      activeMotionTargetText: pendingMotion?.targetText,
      shouldShowMotionVote: shouldShowPendingVote
    )
  }

  // The access token lasts about an hour. The Lock Screen buttons use the copy
  // stored in the app group, so that copy is replaced whenever the token changes.
  @MainActor
  private func applyLockScreenAccessToken(_ freshToken: String?) {
    guard let token = LockScreenTokenRefresh.replacement(
      stored: lockScreenAccessToken,
      fresh: freshToken
    ) else { return }
    lockScreenAccessToken = token
    syncLiveActivityContext()
  }

  // Asking for the session also renews a token that is about to expire.
  @MainActor
  private func refreshLockScreenAccessToken() async {
    guard isQuickAddWidgetEnabled, isLobbyActive else { return }
    let authContext = try? await backendCoordinator.currentSessionAuthContext()
    applyLockScreenAccessToken(authContext?.accessToken)
  }

  @MainActor
  // Fetches and shows the lobby invite code briefly, then hides it again.
  private func revealInviteCodeTemporarily() async {
    isRevealingInviteCode = true
    defer { isRevealingInviteCode = false }

    do {
      let inviteCode = try await backendCoordinator.revealInviteCode(lobbyID: lobbyID)
      revealedInviteCode = inviteCode
      shareableInviteCode = inviteCode
      hideInviteCodeTask?.cancel()
      hideInviteCodeTask = Task {
        try? await Task.sleep(nanoseconds: 10_000_000_000)
        if !Task.isCancelled {
          await MainActor.run {
            revealedInviteCode = nil
          }
        }
      }
    } catch {
      statusMessage = UserFacingError.message(couldNot: "show the invite code", error: error)
    }
  }

  @MainActor
  // Allows only the creator to manually close the lobby.
  private func closeLobby() async {
    guard currentUserIsCreator else {
      statusMessage = "Only the lobby creator can close the lobby."
      return
    }

    isLifecycleActionLoading = true
    defer { isLifecycleActionLoading = false }

    do {
      try await backendCoordinator.closeLobby(lobbyID: lobbyID, closingBy: currentUserNickname)
      liveActivityService.endContext()
      isQuickAddWidgetEnabled = false
      isLobbyActive = false
      lobbyClosedAt = Date()
      statusMessage = "Closing time. Lobby is now closed. Live updates end in 5 hours."
    } catch {
      statusMessage = UserFacingError.message(couldNot: "close the lobby", error: error)
    }
  }

  @MainActor
  private func closeLobbyWithTwoStepConfirmation() async {
    if !isCloseArmed {
      isCloseArmed = true
      statusMessage = "Tap 'Confirm Closing Time' within 8 seconds to close the lobby."
      clearCloseArmTask?.cancel()
      clearCloseArmTask = Task {
        try? await Task.sleep(nanoseconds: 8_000_000_000)
        if !Task.isCancelled {
          await MainActor.run {
            isCloseArmed = false
          }
        }
      }
      return
    }

    isCloseArmed = false
    clearCloseArmTask?.cancel()
    clearCloseArmTask = nil
    await closeLobby()
  }

  @MainActor
  // Requires two taps to leave: leaving deletes the drinks this member logged here.
  private func leaveLobbyWithTwoStepConfirmation() async {
    if !isLeaveArmed {
      isLeaveArmed = true
      statusMessage = "Leaving removes the drinks you logged in this lobby. Tap 'Confirm Leave Lobby' within 8 seconds to leave."
      clearLeaveArmTask?.cancel()
      clearLeaveArmTask = Task {
        try? await Task.sleep(nanoseconds: 8_000_000_000)
        if !Task.isCancelled {
          await MainActor.run {
            isLeaveArmed = false
          }
        }
      }
      return
    }

    isLeaveArmed = false
    clearLeaveArmTask?.cancel()
    clearLeaveArmTask = nil
    await leaveLobby()
  }

  @MainActor
  // Removes the current member and their lobby-specific data, then exits the lobby view.
  private func leaveLobby() async {
    isLifecycleActionLoading = true
    defer { isLifecycleActionLoading = false }

    do {
      try await backendCoordinator.leaveLobby(lobbyID: lobbyID)
      liveActivityService.endContext()
      isQuickAddWidgetEnabled = false
      dismiss()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "leave the lobby", error: error)
    }
  }

  @MainActor
  // Requires two taps to delete a lobby and all associated lobby data.
  private func deleteLobbyWithTwoStepConfirmation() async {
    if !isDeleteArmed {
      isDeleteArmed = true
      statusMessage = "Tap 'Confirm Delete Lobby' within 8 seconds to delete permanently."
      clearDeleteArmTask?.cancel()
      clearDeleteArmTask = Task {
        try? await Task.sleep(nanoseconds: 8_000_000_000)
        if !Task.isCancelled {
          await MainActor.run {
            isDeleteArmed = false
          }
        }
      }
      return
    }

    isLifecycleActionLoading = true
    defer { isLifecycleActionLoading = false }

    do {
      try await backendCoordinator.deleteLobby(lobbyID: lobbyID)
      liveActivityService.endContext()
      isQuickAddWidgetEnabled = false
      isDeleteArmed = false
      clearDeleteArmTask?.cancel()
      clearDeleteArmTask = nil
      dismiss()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "delete the lobby", error: error)
    }
  }

  @MainActor
  // Periodically upserts this user's computed BAC into member_state.
  private func syncCurrentUserBACIfNeeded(at timestamp: Date, force: Bool = false) async {
    guard shouldContinueLiveUpdates else { return }
    let minSyncIntervalSeconds: TimeInterval = 240
    if !force, let lastSyncedAt = lastBacSyncedAt, timestamp.timeIntervalSince(lastSyncedAt) < minSyncIntervalSeconds {
      return
    }

    guard let userId = currentUserID else { return }
    let snapshot = buildBacSnapshot(at: timestamp)
    guard let myBAC = snapshot.current.first(where: { $0.userId == userId })?.bac else { return }

    if !force, let lastValue = lastBacSyncedValue, abs(lastValue - myBAC) < 0.005 {
      return
    }

    do {
      try await backendCoordinator.upsertMemberBAC(
        lobbyID: lobbyID,
        userID: userId,
        bac: myBAC,
        timestamp: timestamp
      )

      lastBacSyncedAt = timestamp
      lastBacSyncedValue = myBAC
    } catch {
      // The five-minute timer tries again by itself; a message every five
      // minutes without signal would only replace what the user just did.
      if LobbyWriteOrigin.ofBACWrite(forced: force).reportsFailure {
        statusMessage = UserFacingError.message(couldNot: "update your BAC for the lobby", error: error)
      }
    }
  }

  // Builds current BAC values and timeline points for every member.
  private func buildBacSnapshot(at timestamp: Date) -> BacSnapshot {
    BACCalculator.snapshot(
      members: members,
      drinks: drinks,
      paramsByUserId: bacParamsByUserId,
      at: timestamp
    )
  }

}
