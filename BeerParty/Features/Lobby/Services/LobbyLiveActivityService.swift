import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

struct LobbyLiveActivityService {
  /// False when Live Activities are switched off for the app (or for the
  /// whole phone) in Settings. Then the Lock Screen buttons cannot be shown.
  var areActivitiesAllowed: Bool {
    #if canImport(ActivityKit)
    return ActivityAuthorizationInfo().areActivitiesEnabled
    #else
    return false
    #endif
  }

  func activeContext() -> LobbyQuickAddContext? {
    guard let defaults = UserDefaults(suiteName: LobbyQuickAddStore.appGroupID),
          let data = defaults.data(forKey: LobbyQuickAddStore.key)
    else {
      return nil
    }

    return try? JSONDecoder().decode(LobbyQuickAddContext.self, from: data)
  }

  func savedCustomPreset(lobbyID: UUID) -> QuickAddDrinkPreset? {
    guard let defaults = UserDefaults(suiteName: LobbyQuickAddStore.appGroupID),
          let data = defaults.data(forKey: LobbyQuickAddStore.customPresetKey(lobbyID: lobbyID))
    else {
      return nil
    }

    return try? JSONDecoder().decode(QuickAddDrinkPreset.self, from: data)
  }

  func saveCustomPreset(_ preset: QuickAddDrinkPreset, lobbyID: UUID) {
    guard let defaults = UserDefaults(suiteName: LobbyQuickAddStore.appGroupID),
          let data = try? JSONEncoder().encode(preset)
    else {
      return
    }

    defaults.set(data, forKey: LobbyQuickAddStore.customPresetKey(lobbyID: lobbyID))
  }

  func updateContext(
    lobbyID: UUID,
    lobbyName: String,
    userID: UUID,
    accessToken: String,
    lastCustomPreset: QuickAddDrinkPreset?,
    activeMotionID: UUID?,
    activeMotionTargetText: String?,
    shouldShowMotionVote: Bool
  ) {
    let context = LobbyQuickAddContext(
      lobbyID: lobbyID,
      lobbyName: lobbyName,
      userID: userID,
      accessToken: accessToken,
      supabaseURL: supabaseURLString,
      supabaseAnonKey: supabaseAnonKeyValue,
      lastCustomPreset: lastCustomPreset,
      activeMotionID: activeMotionID,
      activeMotionTargetText: activeMotionTargetText,
      shouldShowMotionVote: shouldShowMotionVote,
      updatedAt: Date()
    )

    // Asked for every 30 seconds; written only when something differs from
    // what is saved (Q18).
    let contextChanged = !QuickAddContextWrite.saysTheSame(activeContext(), as: context)

    if contextChanged,
       let defaults = UserDefaults(suiteName: LobbyQuickAddStore.appGroupID),
       let data = try? JSONEncoder().encode(context)
    {
      defaults.set(data, forKey: LobbyQuickAddStore.key)
    }

    #if canImport(ActivityKit)
    if #available(iOS 16.2, *) {
      Task { await upsertActivity(with: context, contextChanged: contextChanged) }
    }
    #endif
  }

  /// Ends the Lock Screen buttons when they are this lobby's. Buttons that
  /// were switched on in another lobby stay as they are.
  func endContext(ofLobby lobbyID: UUID) {
    guard QuickAddActivityPlan.mayEnd(
      savedLobbyID: activeContext()?.lobbyID,
      onBehalfOf: lobbyID
    ) else { return }
    endContext()
  }

  /// Ends the Lock Screen buttons whatever lobby they belong to (sign-out).
  func endContext() {
    LobbyQuickAddStore.removeContext(from: UserDefaults(suiteName: LobbyQuickAddStore.appGroupID))

    #if canImport(ActivityKit)
    if #available(iOS 16.2, *) {
      Task {
        for activity in Activity<LobbyQuickAddActivityAttributes>.activities {
          await activity.end(nil, dismissalPolicy: .immediate)
        }
      }
    }
    #endif
  }

  #if canImport(ActivityKit)
  @available(iOS 16.2, *)
  private func upsertActivity(with context: LobbyQuickAddContext, contextChanged: Bool) async {
    let attributes = LobbyQuickAddActivityAttributes(
      lobbyID: context.lobbyID.uuidString,
      lobbyName: context.lobbyName
    )

    let contentState = LobbyQuickAddActivityAttributes.ContentState(
      presets: QuickAddDrinkPreset.defaults,
      lastCustomPreset: context.lastCustomPreset,
      activeMotionID: context.activeMotionID?.uuidString,
      activeMotionTargetText: context.activeMotionTargetText,
      shouldShowMotionVote: context.shouldShowMotionVote ?? false,
      updatedAt: context.updatedAt
    )

    let staleDate = Date().addingTimeInterval(QuickAddContextWrite.staleDateAhead)

    // An activity keeps the lobby name it was started with, so one that
    // belongs to another lobby is ended and a new one started. The list
    // also holds activities that are over (iOS ends one after eight
    // hours): those cannot be updated and are replaced as well.
    let running = Activity<LobbyQuickAddActivityAttributes>.activities
    guard let plan = QuickAddActivityPlan.plan(
      activitiesAllowed: areActivitiesAllowed,
      listed: running.map { activity in
        QuickAddActivityPlan.Listed(
          lobbyID: activity.attributes.lobbyID,
          state: listedState(of: activity.activityState)
        )
      },
      lobbyID: context.lobbyID
    ) else { return }

    for index in plan.end {
      await running[index].end(nil, dismissalPolicy: .immediate)
    }

    if let index = plan.update {
      // The activities are still looked at every time, so that one iOS has
      // ended is replaced (above and below). A running one with nothing new
      // to show is left alone until its stale date comes near.
      guard QuickAddContextWrite.updatesActivity(
        contextChanged: contextChanged,
        staleDate: running[index].content.staleDate,
        now: Date()
      ) else { return }
      await running[index].update(ActivityContent(state: contentState, staleDate: staleDate))
      return
    }

    _ = try? Activity<LobbyQuickAddActivityAttributes>.request(
      attributes: attributes,
      content: ActivityContent(state: contentState, staleDate: staleDate),
      pushType: nil
    )
  }

  @available(iOS 16.2, *)
  private func listedState(of state: ActivityState) -> QuickAddActivityPlan.ListedState {
    switch state {
    case .ended:
      return .ended
    case .dismissed:
      return .dismissed
    default:
      // Active, stale, pending, and whatever iOS adds: can be updated.
      return .live
    }
  }
  #endif
}
