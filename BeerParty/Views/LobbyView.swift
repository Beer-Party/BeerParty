//
//  LobbyView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//
import SwiftUI
import Combine
import MapKit
import CoreLocation

struct LobbyView: View {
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
  // This member's BAC as last written to the server.
  @State private var bacUpload = BACUpload()
  @State private var lastDrinkCursor: Date?
  // The invite code of the header: being fetched, shown, kept for sharing.
  @State private var inviteCodeReveal = InviteCodeReveal()
  @State private var hideInviteCodeTask: Task<Void, Never>?
  // Closing, leaving or deleting on its way, and "the lobby is gone".
  @State private var lifecycle = LobbyLifecycle()
  // The first of the two taps that closing, deleting and leaving ask for.
  @State private var confirmation = TwoTapConfirmation()
  @State private var clearArmTask: Task<Void, Never>?
  @State private var mapPosition: MapCameraPosition = .region(
    MKCoordinateRegion(
      center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
      span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )
  )
  // What the map draws, and whether it has been moved to the members yet.
  @State private var mapRows = MemberMapRows()
  // This member's sharing: the two switches, and whether it has ended, is
  // paused after "Made it home" or stopped while leaving.
  @State private var locationSharing = LobbyLocationSharing()
  @State private var lockScreenAccessToken: String?
  @State private var lastCustomPreset: QuickAddDrinkPreset?
  @State private var isQuickAddWidgetEnabled = false
  @State private var shouldUseManualDrinkAsWidgetCustom = true
  // This member's "Made it home": said already, or on its way right now.
  @State private var madeItHome = MadeItHomeSend()
  private var hasSentMadeItHome: Bool { madeItHome.hasSent }
  // The form for a new motion: destination, minutes, "is being sent".
  @State private var motionProposal = MotionProposal()
  // The motions as last read, "is being read again" and the vote on its way.
  @State private var motionList = LobbyMotionList()
  @State private var isPastMotionsExpanded = false
  @State private var selectedBuddyID: UUID?
  @State private var lobbyClosedAt: Date?
  @State private var isDrinkHistoryExpanded = false
  // The "Edit Drink" sheet, and the drink being saved or deleted right now.
  @State private var drinkCorrection = DrinkCorrection()
  @State private var bacSnapshotCache = BACSnapshotCache()
  // "Made it home", "lobby closed" and "motion due" as read so far, from the
  // prefixed rows in `drinks` and from `lobby_events` (see LobbyEventFeed).
  @State private var systemNotices: [LobbyNotice] = []
  // Kept as state, not read from `scenePhase` where it is needed: the
  // location callback and the timers' tasks run long after the view value
  // they were made with, and state is the same for all of them (Q19).
  @State private var isInBackground = false
  // True once something was left out because the app was in the
  // background; the next time the app is active it is read once.
  @State private var leftOutRefreshInBackground = false
  @FocusState private var focusedDrinkInput: DrinkInputField?

  private let liveTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
  private let bacSyncTimer = Timer.publish(every: 300, on: .main, in: .common).autoconnect()
  private let locationRefreshTimer = Timer.publish(every: 20, on: .main, in: .common).autoconnect()
  private let drinkReloadTimer = Timer.publish(every: 120, on: .main, in: .common).autoconnect()
  private let backendCoordinator = LobbyViewBackendCoordinator()
  @StateObject private var locationTrackingService = LocationTrackingService()
  private let liveActivityService = LobbyLiveActivityService()

  // Renders the lobby UI, including live BAC, chart, and drink entry controls.
  var body: some View {
    let snapshot = bacSnapshotCache.snapshot(
      members: members,
      drinks: drinks,
      paramsByUserId: bacParamsByUserId,
      at: now
    )
    let buddyCandidates = buddyCandidates(from: snapshot)
    let buddyComparison = buddyComparison(from: snapshot)

    ZStack(alignment: .top) {
      Form {
        // Room for the quick-add bar (`QuickAddBar`), which lies over the form.
        Section {
          Color.clear
            .frame(height: 156)
            .listRowBackground(Color.clear)
        }

        LobbyHeaderSection(
          lobbyName: lobbyName,
          isLobbyActive: isLobbyActive,
          isRevealingInviteCode: inviteCodeReveal.isFetching,
          revealedInviteCode: inviteCodeReveal.shown,
          shareableInviteCode: inviteCodeReveal.shareable,
          onRevealInviteCode: { Task { await revealInviteCodeTemporarily() } }
        )
        .aeroRows()

        if let activeMotion {
          ActiveMotionSection(
            motion: activeMotion,
            currentUserID: currentUserID,
            voteInFlightID: motionList.voteInFlightID,
            onVote: { vote in
              Task { await castMotionVote(motionID: activeMotion.id, vote: vote) }
            }
          )
          .aeroRows()
        }

        LiveBACSection(
          isLoading: isLoadingAnalytics,
          rows: LiveBACRows.rows(
            current: snapshot.current,
            members: members,
            currentUserID: currentUserID,
            homeUserIDs: LobbyEventFeed.homeUserIDs(
              in: systemNotices,
              currentUserID: currentUserID,
              currentUserHasSent: hasSentMadeItHome
            )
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

        BACGraphSection(snapshot: snapshot, now: now)
        .aeroRows()

        MemberMapSection(
          isAppActive: scenePhase == .active,
          rows: visibleLocationRows,
          currentUserID: currentUserID,
          mapPosition: $mapPosition,
          sharesInForeground: $locationSharing.sharesInForeground,
          sharesInBackground: $locationSharing.sharesInBackground,
          showsPausedHint: locationSharing.showsPausedHint,
          showsSettingsHint: LocationTrackingPlan.needsSettingsHint(
            wantsTracking: locationSharing.sharesInForeground,
            status: locationTrackingService.authorizationStatus
          ),
          showsPreciseHint: LocationTrackingPlan.needsPreciseHint(
            wantsTracking: locationSharing.sharesInForeground,
            status: locationTrackingService.authorizationStatus,
            accuracy: locationTrackingService.accuracyAuthorization
          ),
          onRecentre: { withAnimation { _ = frameVisibleMembers() } },
          onForegroundSharingChange: {
            // Switching it by hand is the way to share again after "Made it home".
            locationSharing.foregroundSwitchChanged()
            Task { await updateLocationSharingPreference() }
          },
          onBackgroundSharingChange: { Task { await updateLocationSharingPreference() } }
        )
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

        LobbyActionsSection(
          state: LobbyActions.Situation(
            isCreator: currentUserIsCreator,
            isLobbyActive: isLobbyActive,
            hasNickname: currentUserNickname != nil,
            hasSentMadeItHome: hasSentMadeItHome,
            isSendingMadeItHome: madeItHome.isSending,
            canSendMadeItHome: canSendMadeItHome,
            isLifecycleActionLoading: lifecycle.isActionRunning,
            isCloseArmed: confirmation.isArmed(.closingTime),
            isDeleteArmed: confirmation.isArmed(.deleteLobby),
            isLeaveArmed: confirmation.isArmed(.leaveLobby)
          ),
          onAction: { kind in
            Task {
              switch kind {
              case .madeItHome: await sendMadeItHome()
              case .closingTime: await closeLobbyWithTwoStepConfirmation()
              case .deleteLobby: await deleteLobbyWithTwoStepConfirmation()
              case .leaveLobby: await leaveLobbyWithTwoStepConfirmation()
              }
            }
          }
        )

        MotionsSection(
          isLobbyActive: isLobbyActive,
          targetText: $motionProposal.targetText,
          delayMinutes: $motionProposal.delayMinutes,
          isCreating: motionProposal.isSending,
          hasActiveMotion: activeMotion != nil,
          pastMotions: motionList.past,
          isPastExpanded: $isPastMotionsExpanded,
          onCreate: { Task { await createMotion() } }
        )
        .aeroRows()

        DrinkHistorySection(
          drinks: currentUserDrinkHistory,
          isExpanded: $isDrinkHistoryExpanded,
          busyDrinkID: drinkCorrection.deletingID,
          canModify: { canModifyDrink($0) },
          onEdit: { drinkCorrection.begin($0) },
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
        QuickAddBar(isDisabled: isSubmitting) { preset in
          Task { await addDrink(name: preset.name, volumeMl: preset.volumeMl, abv: preset.abv) }
        }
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
      // Own task, as in the hub: the reload changes view state at every
      // step, and SwiftUI can cancel the refresh task (and the request
      // with it) when the view updates.
      await Task { await loadLobbyAnalytics() }.value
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
    .sheet(item: editedDrink) { drink in
      DrinkEditSheet(
        draft: $drinkCorrection.draft,
        isSaving: drinkCorrection.isSaving,
        canModify: canModifyDrink(drink),
        onCancel: { drinkCorrection.close() },
        onSave: { Task { await saveDrinkEdit(drink) } }
      )
    }
    .alert(LobbyOpenState.goneMessage, isPresented: $lifecycle.isShowingGoneAlert) {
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
      // Behind the lock screen only what the background needs (Q19).
      let asksMembers = mayRunOnTimer(.memberIDs)
      let asksMotions = mayRunOnTimer(.motions)
      let asksNewDrinks = mayRunOnTimer(.newDrinks)
      Task {
        if pollsStatusAndMotions {
          await refreshLobbyActivityStatus()
        }
        if asksMembers {
          await refreshMembersIfNeeded()
        }
        if pollsStatusAndMotions, asksMotions {
          await refreshMotionsIfNeeded()
        }
        if shouldContinueLiveUpdates {
          if asksNewDrinks {
            await refreshNewDrinksIfNeeded()
          }
        } else {
          locationTrackingService.stopTracking()
        }
      }
    }
    .onReceive(bacSyncTimer) { latest in
      guard shouldContinueLiveUpdates, mayRunOnTimer(.ownBAC) else { return }
      Task { await syncCurrentUserBACIfNeeded(at: latest) }
    }
    .onReceive(locationRefreshTimer) { _ in
      guard shouldContinueLiveUpdates else {
        endLocationSharing()
        return
      }
      if locationSharing.isPausedAfterHome {
        // Tries the clearing of the stored position again if it failed.
        endLocationSharing()
      }
      let asksMemberPositions = mayRunOnTimer(.memberPositions)
      Task {
        await resendOwnLocationIfDue()
        if asksMemberPositions {
          await refreshMemberLocations()
        }
      }
    }
    .onReceive(drinkReloadTimer) { _ in
      let asksAllDrinks = mayRunOnTimer(.allDrinks)
      let asksRoster = mayRunOnTimer(.roster)
      Task {
        if asksAllDrinks {
          await reloadAllDrinksIfNeeded()
        }
        if asksRoster {
          await reloadRosterIfChanged()
        }
      }
    }
    .onChange(of: scenePhase) { _, phase in
      isInBackground = phase == .background
      guard phase == .active, leftOutRefreshInBackground else { return }
      leftOutRefreshInBackground = false
      now = Date()
      Task { await catchUpAfterBackground() }
    }
    .onChange(of: isLobbyActive) { _, isActive in
      // Closed, or deleted by its host: nobody is sent anywhere any more.
      guard !isActive else { return }
      Task { await MotionReminderService().cancel(lobbyID: lobbyID) }
    }
    .onChange(of: members.map(\.userId)) { _, ids in
      if let selectedBuddyID, !ids.contains(selectedBuddyID) {
        self.selectedBuddyID = nil
      }
    }
    .onDisappear {
      hideInviteCodeTask?.cancel()
      hideInviteCodeTask = nil
      clearArmTask?.cancel()
      clearArmTask = nil
      confirmation.reset()
      endLocationSharing()
    }
  }

  private var visibleLocationRows: [MemberLocationData] {
    mapRows.visible(now: Date())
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
    motionList.active
  }

  private var shouldContinueLiveUpdates: Bool {
    LobbyPolling.liveUpdatesContinue(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: Date())
  }

  // Whether a timer tick may ask for this now. In the foreground always; in
  // the background only what LobbyPolling.mayRun allows, and what was left
  // out is read once when the app is active again.
  private func mayRunOnTimer(_ refresh: LobbyPolling.Refresh) -> Bool {
    let mayRun = LobbyPolling.mayRun(
      refresh,
      isInBackground: isInBackground,
      isQuickAddOn: isQuickAddWidgetEnabled
    )
    if !mayRun {
      leftOutRefreshInBackground = true
    }
    return mayRun
  }

  // One round of what the timers left out while the app was in the background.
  @MainActor
  private func catchUpAfterBackground() async {
    for refresh in LobbyPolling.catchUp(wasQuickAddOn: isQuickAddWidgetEnabled) {
      switch refresh {
      case .motions:
        let pollsMotions = LobbyPolling.shouldPollStatusAndMotions(
          isLobbyActive: isLobbyActive,
          closedAt: lobbyClosedAt,
          hasMotionOpenForVoting: activeMotion != nil,
          now: Date()
        )
        if pollsMotions {
          await refreshMotionsIfNeeded()
        }
      case .newDrinks:
        await refreshNewDrinksIfNeeded()
      case .memberPositions:
        if shouldContinueLiveUpdates {
          await refreshMemberLocations()
        }
      case .allDrinks:
        await reloadAllDrinksIfNeeded()
      case .roster:
        await reloadRosterIfChanged()
      case .ownBAC:
        await syncCurrentUserBACIfNeeded(at: Date())
      case .lobbyStatus, .ownPosition, .memberIDs:
        // Never left out, or covered by the roster.
        break
      }
    }
  }

  // Also after "Closing Time", for as long as the other phones still listen.
  private var canSendMadeItHome: Bool {
    MadeItHomeWindow.canSend(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: now)
  }

  private func canModifyDrink(_ drink: LobbyDrink) -> Bool {
    DrinkHistory.canModify(drink, currentUserID: currentUserID, isLobbyActive: isLobbyActive, now: now)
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

  // The drink in the "Edit Drink" sheet. The sheet sets it to nil when it is
  // swiped away.
  private var editedDrink: Binding<LobbyDrink?> {
    Binding(
      get: { drinkCorrection.editing },
      set: { if $0 == nil { drinkCorrection.close() } }
    )
  }

  @MainActor
  private func saveDrinkEdit(_ drink: LobbyDrink) async {
    let changes: DrinkCorrection.Changes
    switch drinkCorrection.save(drink, canModify: canModifyDrink(drink)) {
    case .refused(let message):
      statusMessage = message
      return
    case .incomplete:
      return
    case .send(let toSend):
      changes = toSend
    }

    statusMessage = ""
    defer { drinkCorrection.finishSaving() }

    do {
      let updatedDrink = try await backendCoordinator.updateDrink(
        lobbyID: lobbyID,
        drinkID: changes.drinkID,
        name: changes.name,
        volumeMl: changes.volumeMl,
        abv: changes.abv
      )

      if let index = drinks.firstIndex(where: { $0.id == updatedDrink.id }) {
        drinks[index] = updatedDrink
        drinks.sort { $0.consumedAt < $1.consumedAt }
      }

      drinkCorrection.saved()
      statusMessage = "Updated \(updatedDrink.name)."
      await syncCurrentUserBACIfNeeded(at: Date(), force: true)
      syncLiveActivityContext()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "update the drink", error: error)
    }
  }

  @MainActor
  private func deleteDrink(_ drink: LobbyDrink) async {
    guard drinkCorrection.beginDeleting(drink, canModify: canModifyDrink(drink)) else {
      statusMessage = DrinkCorrection.deleteRefusal
      return
    }

    statusMessage = ""
    defer { drinkCorrection.finishDeleting() }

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
      // Not moved up to the new drink: rows other phones wrote since the
      // last refresh would be skipped (B33).
      lastDrinkCursor = DrinkListReload.cursorAfterOwnInsert(
        current: lastDrinkCursor,
        inserted: insertedDrink
      )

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
    guard madeItHome.maySend else { return }
    guard MadeItHomeWindow.canSend(isLobbyActive: isLobbyActive, closedAt: lobbyClosedAt, now: Date()) else {
      statusMessage = MadeItHomeWindow.closedMessage
      return
    }

    guard madeItHome.begin() else { return }
    defer { madeItHome.finish() }

    do {
      try await backendCoordinator.sendMadeItHome(
        lobbyID: lobbyID,
        nickname: currentUserNickname,
        closedAt: lobbyClosedAt
      )
      madeItHome.sent()
      // Friends want to know that someone arrived, not where they live: stop
      // uploading the position and remove the stored one.
      let endsSharing = locationSharing.madeItHome()
      if endsSharing {
        endLocationSharing()
        // The own pin goes at once; the other phones drop it at their next
        // 20-second refresh.
        mapRows.remove(userID: currentUserID)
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
      // Never back to "not said" here (MadeItHomeSend).
      madeItHome.loaded(
        found: MadeItHomeOnce.hasSent(in: payload.drinks, userID: payload.currentUserID)
      )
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
      // A lobby that ran out after 24 hours has no closing note: it closed
      // at the moment it ran out.
      lobbyClosedAt = LobbyExpiry.closedAt(
        note: LobbyEventFeed.closedAt(in: systemNotices),
        isOpen: meta.isActive,
        createdAt: meta.createdAt,
        now: Date()
      )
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
      // A load that was called off (the screen went away) has not failed.
      guard !UserFacingError.isCancellation(error) else { return }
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
      motionTarget: { motionID in motionList.targetText(of: motionID) }
    )
    guard let announcement else { return }
    if case .lobbyClosed(let closedAt) = announcement {
      lobbyClosedAt = closedAt
      isLobbyActive = false
    }
    statusMessage = announcement.message
  }

  private var isDrinkMutationInFlight: Bool {
    isSubmitting || drinkCorrection.isBusy
  }

  // Every two minutes: reloads the whole drink list, so other members' edits and
  // deletions, and drinks the cursor above skipped, reach this phone as well.
  @MainActor
  private func reloadAllDrinksIfNeeded() async {
    guard shouldContinueLiveUpdates, !isDrinkMutationInFlight else { return }
    let shownBefore = drinks
    do {
      let fetched = try await backendCoordinator.fetchAllDrinks(lobbyID: lobbyID)
      // "Made it home", "lobby closed" and "motion due" rows that the
      // 30-second refresh skipped are said now. What was seen before is not
      // said again (LobbyEventFeed.merge).
      announceNewSystemNotices(LobbyEventFeed.notices(fromDrinkRows: fetched))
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
    guard lifecycle.asksForStatus else { return }
    do {
      let meta = try await backendCoordinator.refreshLobbyMeta(lobbyID: lobbyID)
      lobbyCreatorID = meta.createdBy
      let wasActive = isLobbyActive
      isLobbyActive = meta.isActive
      if wasActive && !meta.isActive {
        if lobbyClosedAt == nil {
          // Seen closing while the screen was open. When it ran out, that
          // moment is the closing time on every phone; otherwise now.
          lobbyClosedAt = LobbyExpiry.closedAt(
            note: nil,
            isOpen: false,
            createdAt: meta.createdAt,
            now: Date()
          ) ?? Date()
        }
        confirmation.disarm(.closingTime)
        liveActivityService.endContext(ofLobby: lobbyID)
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
    // Once only, and not while this phone is deleting or leaving the lobby
    // itself (LobbyLifecycle). The alert is shown from here on.
    guard lifecycle.lobbyIsGone() else { return }
    isLobbyActive = false
    // Only when the Lock Screen buttons belong to this lobby, not to another one.
    liveActivityService.endContext(ofLobby: lobbyID)
    isQuickAddWidgetEnabled = false
    endLocationSharing()
    drinkCorrection.close()
    focusedDrinkInput = nil
  }

  // The parsing of system-event rows lives in LobbySystemEvent.
  private func isSystemEvent(_ drink: LobbyDrink) -> Bool {
    LobbySystemEvent.isSystemEvent(drink)
  }

  @MainActor
  private func createMotion() async {
    // Whether it may be sent, and with which words, is decided by
    // MotionProposal; this screen sends it and says how it went.
    let attempt = motionProposal.begin(
      isLobbyActive: isLobbyActive,
      hasActiveMotion: activeMotion != nil,
      nickname: currentUserNickname
    )
    switch attempt {
    case .refused(let message):
      statusMessage = message
    case .nothingTyped:
      break
    case .send(let target, let delayMinutes, let proposerNickname):
      // "Creating..." stays until the list has been read again, as before.
      defer { motionProposal.finish() }
      do {
        _ = try await backendCoordinator.createMotion(
          lobbyID: lobbyID,
          targetText: target,
          delayMinutes: delayMinutes,
          proposerNickname: proposerNickname
        )
        motionProposal.created()
        statusMessage = "Motion opened for voting."
        // The first motion or vote is when the system asks whether
        // "Motion time" may be shown as a notification. Not waited for:
        // the motion is on screen while the question is open.
        Task { await MotionReminderService().askForPermissionIfNeeded() }
        await refreshMotionsIfNeeded(force: true)
      } catch {
        switch MotionProposal.failure(
          refusedAsSecondOpenMotion: DatabaseError.isUniqueViolation(error)
        ) {
        case .anotherMotionIsOpen(let message):
          // Another member's motion got there first. The words stay in the
          // field; the other motion is shown at once, not in 30 seconds.
          statusMessage = message
          await refreshMotionsIfNeeded(force: true)
        case .other:
          statusMessage = UserFacingError.message(couldNot: "create the motion", error: error)
        }
      }
    }
  }

  @MainActor
  private func castMotionVote(motionID: UUID, vote: MotionVoteChoice) async {
    motionList.beginVote(on: motionID)
    defer { motionList.finishVote() }
    do {
      try await backendCoordinator.castMotionVote(
        lobbyID: lobbyID,
        motionID: motionID,
        vote: vote
      )
      statusMessage = vote == .aye ? "Aye vote submitted." : "Neigh vote submitted."
      Task { await MotionReminderService().askForPermissionIfNeeded() }
      await refreshMotionsIfNeeded(force: true)
    } catch {
      statusMessage = UserFacingError.message(couldNot: "submit your vote", error: error)
    }
  }

  @MainActor
  private func refreshMotionsIfNeeded(force: Bool = false) async {
    guard motionList.beginRefresh(force: force) else { return }
    defer { motionList.finishRefresh() }

    do {
      let fetched = try await backendCoordinator.fetchMotions(lobbyID: lobbyID)
      motionList.replace(with: fetched)
      await resolveAndNotifyMotionsIfNeeded(from: fetched)
      syncLiveActivityContext()
      // "Motion time" for a phone in a pocket: planned on this phone for a
      // motion that passed, taken back when it no longer applies (U23).
      await MotionReminderService().sync(
        motions: motionList.all,
        lobbyID: lobbyID,
        lobbyName: lobbyName,
        isLobbyActive: isLobbyActive
      )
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
      motionList.replace(with: latest)
    }

    for motion in LobbyMotionList.dueForAnnouncement(in: latest, now: now) {
      let didNotify = (try? await backendCoordinator.notifyMotionArrivalIfNeeded(
        lobbyID: lobbyID,
        motionID: motion.id,
        targetText: motion.targetText
      )) ?? false
      if didNotify {
        statusMessage = LobbyAnnouncement.motionDue(target: motion.targetText).message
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

  @MainActor
  private func loadLocationExperience() async {
    guard let currentUserID else { return }

    // This runs at every load, also on pull-to-refresh. A request that
    // failed is not "sharing off": the switches, the tracking and the stored
    // position stay as they are (B36).
    let loaded = try? await backendCoordinator.fetchLocationSharingSettings(userID: currentUserID)
    let step = LocationSettingsLoad.step(loaded: loaded, hasEarlierSettings: locationSharing.hasSettings)
    switch step {
    case .use(let settings):
      locationSharing.use(settings)
    case .keepEarlier:
      break
    case .unknown:
      // Not in a lobby whose live updates have ended: nothing is shared
      // there, and its "closed" line matters more.
      if shouldContinueLiveUpdates {
        statusMessage = LocationSettingsLoad.unknownMessage
      }
    }

    locationTrackingService.onLocationUpdate = { location in
      Task { await handleOwnLocationUpdate(location) }
    }

    if step.appliesToTracking {
      refreshLocationTrackingState()
    }
    await refreshMemberLocations()
  }

  @MainActor
  private func refreshLocationTrackingState() {
    // Which of the four it is, and why, is decided by LobbyLocationSharing.
    switch locationSharing.trackingStep(continuesLiveUpdates: shouldContinueLiveUpdates) {
    case .stopWithoutClearing:
      locationTrackingService.stopTracking()
    case .endSharing:
      endLocationSharing()
    case .start(let allowsBackground):
      locationSharing.trackingStarted()
      locationTrackingService.startTracking(allowsBackground: allowsBackground)
    case .stopAndClear:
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
    guard let currentUserID, locationSharing.beginEndingSharing() else { return }

    Task {
      do {
        try await backendCoordinator.clearMemberLocation(lobbyID: lobbyID, userID: currentUserID)
      } catch {
        // Let the next timer tick try again while the view is still on screen.
        locationSharing.endingSharingFailed()
      }
    }
  }

  @MainActor
  private func updateLocationSharingPreference() async {
    locationSharing.alignBackgroundSwitch()

    guard let userID = currentUserID else { return }
    do {
      try await backendCoordinator.saveLocationSharingPreference(
        userID: userID,
        shareForeground: locationSharing.sharesInForeground,
        shareBackground: locationSharing.backgroundToSave
      )
      // What the switches show is saved now, whatever the load said, and
      // the first upload after this may say that it failed.
      locationSharing.preferenceSaved()
      refreshLocationTrackingState()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "save your location setting", error: error)
    }
  }

  private var mayUploadOwnLocation: Bool {
    locationSharing.mayUpload(continuesLiveUpdates: shouldContinueLiveUpdates)
  }

  @MainActor
  private func handleOwnLocationUpdate(_ location: CLLocation, isResend: Bool = false) async {
    guard mayUploadOwnLocation else { return }
    guard let currentUserID else { return }

    // New positions keep coming while walking. Without signal each one fails,
    // so only the first upload after sharing was switched on reports it.
    let origin = locationSharing.beginUpload(isResend: isResend)

    do {
      let uploadedAt = Date()
      try await backendCoordinator.upsertMemberLocation(
        lobbyID: lobbyID,
        userID: currentUserID,
        lat: location.coordinate.latitude,
        lng: location.coordinate.longitude,
        timestamp: uploadedAt
      )
      locationSharing.uploaded(at: uploadedAt)
      // The map is not drawn in the background (Q19).
      if mayRunOnTimer(.memberPositions) {
        await refreshMemberLocations()
      }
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
      isSharing: mayUploadOwnLocation,
      isLocationAllowed: LocationTrackingPlan.step(
        wantsTracking: true,
        status: locationTrackingService.authorizationStatus
      ) == .start,
      hasLocation: lastLocation != nil,
      lastUploadAt: locationSharing.lastUploadAt,
      now: Date()
    ), let lastLocation else { return }

    await handleOwnLocationUpdate(lastLocation, isResend: true)
  }

  @MainActor
  private func refreshMemberLocations() async {
    do {
      let rows = try await backendCoordinator.fetchMemberLocations(lobbyID: lobbyID)
      mapRows.loaded(rows)

      if mapRows.wantsCentring, frameVisibleMembers() {
        mapRows.centred()
      }
    } catch {
      // Ignore transient map refresh failures.
    }
  }

  // Moves the map so every member with a fresh location is in view. Returns false
  // when nobody is sharing a location yet.
  @MainActor
  private func frameVisibleMembers() -> Bool {
    guard let region = MemberMapFraming.region(for: mapRows.coordinates(now: Date())) else {
      return false
    }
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
      // Only a tap on the switch comes here, not this screen putting it
      // back itself. Buttons of another lobby are not this switch's to end.
      guard liveActivityService.activeContext()?.lobbyID == lobbyID else { return }
      liveActivityService.endContext()
      statusMessage = "Widget quick add deactivated."
      return
    }

    guard isLobbyActive else {
      liveActivityService.endContext(ofLobby: lobbyID)
      isQuickAddWidgetEnabled = false
      statusMessage = "This lobby is closed. Widget quick add is unavailable."
      return
    }

    // With Live Activities switched off in Settings nothing would appear on
    // the Lock Screen: put the switch back and say where to allow them.
    guard liveActivityService.areActivitiesAllowed else {
      liveActivityService.endContext(ofLobby: lobbyID)
      isQuickAddWidgetEnabled = false
      statusMessage = QuickAddWidgetSection.activitiesSwitchedOffMessage
      return
    }

    if lockScreenAccessToken == nil,
       let authContext = try? await backendCoordinator.currentSessionAuthContext()
    {
      currentUserID = authContext.userID
      lockScreenAccessToken = authContext.accessToken
    }

    guard currentUserID != nil, lockScreenAccessToken != nil else {
      liveActivityService.endContext(ofLobby: lobbyID)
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
  // Fetches and shows the lobby invite code briefly, then hides it again
  // (see `InviteCodeReveal`).
  private func revealInviteCodeTemporarily() async {
    inviteCodeReveal.beginFetching()

    do {
      let inviteCode = try await backendCoordinator.revealInviteCode(lobbyID: lobbyID)
      let showing = inviteCodeReveal.show(inviteCode)
      hideInviteCodeTask?.cancel()
      hideInviteCodeTask = Task {
        try? await Task.sleep(nanoseconds: UInt64(InviteCodeReveal.window * 1_000_000_000))
        if !Task.isCancelled {
          await MainActor.run {
            inviteCodeReveal.hide(showing: showing)
          }
        }
      }
    } catch {
      inviteCodeReveal.fetchFailed()
      statusMessage = UserFacingError.message(couldNot: "show the invite code", error: error)
    }
  }

  @MainActor
  // Allows only the creator to manually close the lobby.
  private func closeLobby() async {
    if let refusal = LobbyLifecycle.closeRefusal(isCreator: currentUserIsCreator) {
      statusMessage = refusal
      return
    }

    lifecycle.beginAction()
    defer { lifecycle.finishAction() }

    do {
      try await backendCoordinator.closeLobby(lobbyID: lobbyID, closingBy: currentUserNickname)
      liveActivityService.endContext(ofLobby: lobbyID)
      isQuickAddWidgetEnabled = false
      isLobbyActive = false
      lobbyClosedAt = Date()
      statusMessage = "Closing time. Lobby is now closed. Live updates end in 5 hours."
    } catch {
      statusMessage = UserFacingError.message(couldNot: "close the lobby", error: error)
    }
  }

  @MainActor
  // One tap on "Closing Time", "Delete Lobby" or "Leave Lobby". True when it
  // was the confirming second tap; after a first tap the prompt is shown and
  // the button goes back to normal by itself (see `TwoTapConfirmation`).
  private func isConfirmingTap(on kind: LobbyActions.Kind) -> Bool {
    switch confirmation.tap(kind) {
    case .confirmed:
      clearArmTask?.cancel()
      clearArmTask = nil
      return true
    case .armed(let prompt, let arming):
      statusMessage = prompt
      clearArmTask?.cancel()
      clearArmTask = Task {
        try? await Task.sleep(nanoseconds: UInt64(TwoTapConfirmation.window * 1_000_000_000))
        if !Task.isCancelled {
          await MainActor.run {
            confirmation.expire(arming: arming)
          }
        }
      }
      return false
    }
  }

  @MainActor
  private func closeLobbyWithTwoStepConfirmation() async {
    guard isConfirmingTap(on: .closingTime) else { return }
    await closeLobby()
  }

  @MainActor
  // Requires two taps to leave: leaving deletes the drinks this member logged here.
  private func leaveLobbyWithTwoStepConfirmation() async {
    guard isConfirmingTap(on: .leaveLobby) else { return }
    await leaveLobby()
  }

  @MainActor
  // Removes the current member and their lobby-specific data, then exits the lobby view.
  private func leaveLobby() async {
    lifecycle.beginAction()
    defer { lifecycle.finishAction() }

    // Stop writing positions before the first row is deleted. An upload is
    // an upsert: arriving after the delete it would put this member's
    // position back into the lobby (S16).
    locationSharing.beginLeaving()
    locationTrackingService.stopTracking()

    do {
      try await backendCoordinator.leaveLobby(lobbyID: lobbyID)
      liveActivityService.endContext(ofLobby: lobbyID)
      isQuickAddWidgetEnabled = false
      dismiss()
    } catch {
      // Still a member: share again as the switches say.
      locationSharing.leavingFailed()
      refreshLocationTrackingState()
      statusMessage = UserFacingError.message(couldNot: "leave the lobby", error: error)
    }
  }

  @MainActor
  // Requires two taps to delete a lobby and all associated lobby data.
  private func deleteLobbyWithTwoStepConfirmation() async {
    guard isConfirmingTap(on: .deleteLobby) else { return }

    lifecycle.beginAction()
    defer { lifecycle.finishAction() }

    do {
      try await backendCoordinator.deleteLobby(lobbyID: lobbyID)
      liveActivityService.endContext(ofLobby: lobbyID)
      isQuickAddWidgetEnabled = false
      dismiss()
    } catch {
      statusMessage = UserFacingError.message(couldNot: "delete the lobby", error: error)
    }
  }

  @MainActor
  // Periodically upserts this user's computed BAC into member_state.
  private func syncCurrentUserBACIfNeeded(at timestamp: Date, force: Bool = false) async {
    // This write is an upsert into `member_state` as well.
    guard shouldContinueLiveUpdates, !locationSharing.isLeavingLobby else { return }
    guard bacUpload.mayBeDue(at: timestamp, forced: force) else { return }

    guard let userId = currentUserID else { return }
    let snapshot = buildBacSnapshot(at: timestamp)
    guard let myBAC = snapshot.current.first(where: { $0.userId == userId })?.bac else { return }

    guard bacUpload.isWorthSending(myBAC, forced: force) else { return }

    do {
      try await backendCoordinator.upsertMemberBAC(
        lobbyID: lobbyID,
        userID: userId,
        bac: myBAC
      )

      bacUpload.sent(myBAC, at: timestamp)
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
