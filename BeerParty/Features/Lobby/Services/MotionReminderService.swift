import Foundation
import UserNotifications

/// Plans and takes back the "Motion time" notifications on this phone
/// (`MotionReminders` decides which). Local notifications only: nothing is
/// sent to a server, and a phone that never saw a motion's result is not
/// reached. Without the user's permission nothing is planned and nothing
/// else changes.
struct MotionReminderService {
  /// Shows the system's question "allow notifications?" if it was never
  /// answered. Called when the user proposes a motion or votes, not at
  /// launch. After an answer, either way, this does nothing.
  func askForPermissionIfNeeded() async {
    let center = UNUserNotificationCenter.current()
    let settings = await center.notificationSettings()
    guard settings.authorizationStatus == .notDetermined else { return }
    _ = try? await center.requestAuthorization(options: [.alert, .sound])
  }

  /// Brings the planned notifications of one lobby in line with its
  /// motions as last read.
  func sync(
    motions: [LobbyMotion],
    lobbyID: UUID,
    lobbyName: String,
    isLobbyActive: Bool
  ) async {
    let center = UNUserNotificationCenter.current()
    let planned = await center.pendingNotificationRequests().map(\.identifier)
    let now = Date()
    let plan = MotionReminders.plan(
      motions: motions,
      lobbyID: lobbyID,
      lobbyName: lobbyName,
      isLobbyActive: isLobbyActive,
      plannedIdentifiers: planned,
      now: now
    )
    guard !plan.isEmpty else { return }

    if !plan.toCancel.isEmpty {
      center.removePendingNotificationRequests(withIdentifiers: plan.toCancel)
    }

    guard !plan.toPlan.isEmpty, await isAllowed(center) else { return }
    for reminder in plan.toPlan {
      let content = UNMutableNotificationContent()
      content.title = reminder.title
      content.body = reminder.body
      content.sound = .default
      let trigger = UNTimeIntervalNotificationTrigger(
        timeInterval: max(1, reminder.fireAt.timeIntervalSince(now)),
        repeats: false
      )
      let request = UNNotificationRequest(
        identifier: reminder.identifier,
        content: content,
        trigger: trigger
      )
      // A failure is not shown; the next read of the motions tries again.
      try? await center.add(request)
    }
  }

  /// Takes back what is planned for one lobby: it was closed, left or
  /// deleted.
  func cancel(lobbyID: UUID) async {
    let center = UNUserNotificationCenter.current()
    let planned = await center.pendingNotificationRequests().map(\.identifier)
    let own = MotionReminders.identifiers(ofLobby: lobbyID, in: planned)
    guard !own.isEmpty else { return }
    center.removePendingNotificationRequests(withIdentifiers: own)
  }

  /// Takes back what is planned for any lobby: the user signed out.
  func cancelAll() async {
    let center = UNUserNotificationCenter.current()
    let planned = await center.pendingNotificationRequests().map(\.identifier)
    let own = MotionReminders.allIdentifiers(in: planned)
    guard !own.isEmpty else { return }
    center.removePendingNotificationRequests(withIdentifiers: own)
  }

  private func isAllowed(_ center: UNUserNotificationCenter) async -> Bool {
    let status = await center.notificationSettings().authorizationStatus
    return status == .authorized || status == .provisional
  }
}
