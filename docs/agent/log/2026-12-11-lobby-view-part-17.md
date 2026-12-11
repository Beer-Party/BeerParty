# 2026-12-11: Q2 part 17, the quick-add bar leaves LobbyView

- The four drink buttons fixed to the top of an open lobby (beer, wine,
  shot, water) are their own view, `QuickAddBar`
  (`Features/Lobby/Views/QuickAddBar.swift`). It takes "is a drink being
  added" and a closure for the tap; the lobby screen still adds the
  drink and still places the bar over the form (`zIndex`).
- Three private wrappers in `LobbyView` that nothing called are gone
  (`madeItHomeNickname`, `closedAtTime`, `motionArrivalTarget`); the
  callers have used `LobbySystemEvent` and `LobbyEventFeed` directly
  since part 2 and B5 step 3b.
- Nothing a user sees changes: same buttons, same sizes, same order of
  modifiers, same VoiceOver labels.
- `LobbyView.swift` is now 1,415 lines. Every section of the screen is
  its own view. What is left is the state (about 55 `@State`
  properties) and the loading and timer code: the view model.
- A first cut for the view model, for a later run. Doing it in one
  piece would be a pull request nobody can review in five minutes, so
  take one group of state at a time, each into its own small
  observable type that `LobbyView` holds, moving the functions that
  only touch that group:
  1. Location: `locationRows`, `currentUserShareForeground`,
     `currentUserShareBackground`, `hasCenteredMap`,
     `hasEndedLocationSharing`, `isSharingPausedAfterHome`,
     `lastOwnLocationUploadAt`, `reportsNextLocationFailure`,
     `mapPosition`, and the functions from `loadLocationExperience` to
     `frameVisibleMembers` (about 160 lines). Wait until today's pull
     request for B36 is merged; it changes the same lines.
  2. Motions: `motions`, `motionTargetText`, `motionDelayMinutes`,
     `isCreatingMotion`, `isRefreshingMotions`, `motionVoteInFlightID`,
     and `createMotion` to `resolveAndNotifyMotionsIfNeeded`.
  3. Quick add: `lockScreenAccessToken`, `lastCustomPreset`,
     `isQuickAddWidgetEnabled`, and `loadQuickAddWidgetState` to
     `refreshLockScreenAccessToken`. Wait for today's U18.
  4. Lifecycle (close, leave, delete, invite code), then drinks and
     the load itself.
  Each of these writes `statusMessage` and reads `isLobbyActive`,
  `currentUserID` and `lobbyClosedAt`; pass those in (a closure for the
  message), do not share one big object.
- View code only, so no new unit test. The labels the buttons speak are
  covered by `QuickAddAccessibilityTests`.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - Open lobby: the four buttons are at the top as before, stay there
    while the form scrolls, and a tap adds the drink ("Added Beer.").
  - While one drink is being added the four buttons are greyed out for
    a moment.
  - A closed lobby shows no buttons.
- Backlog: Q2 part 17 added and ticked; Q2 itself stays open.
