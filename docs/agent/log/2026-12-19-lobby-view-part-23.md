# 2026-12-19: Q2 part 23, the lobby's end leaves LobbyView

- The lifecycle group, not quick add, which the log of part 22 named
  as next: quick add would turn `isQuickAddWidgetEnabled` into a
  property of a new value, and today's Q19 pull request reads that
  name in `LobbyView`. The two would merge without a conflict and
  then not build. Quick add is the next part once Q19 is merged or
  closed.
- Before: three properties in `LobbyView`
  (`isLifecycleActionLoading`, `isLobbyGone`,
  `isShowingLobbyGoneAlert`), and in `handleLobbyGone` the rule that
  joins them: said once, and not while this phone is itself closing,
  leaving or deleting the lobby.
- Now: one value, `LobbyLifecycle`
  (`Features/Lobby/LobbyLifecycle.swift`), made like
  `LobbyMotionList` and `LobbyLocationSharing`: no UI, no network.
  `beginAction()` / `finishAction()` around the three requests,
  `lobbyIsGone()` answers whether the screen has to react (and shows
  the alert), `asksForStatus` stops the 30-second status question,
  `closeRefusal(isCreator:)` holds the sentence for a non-creator.
- `LobbyView` still sends every request, ends quick add and location
  sharing, and says the sentences. The two-tap confirmation was
  already its own value (`TwoTapConfirmation`).
- Nothing a user sees changes.
- `LobbyView.swift` is 1,418 lines (was 1,421) and has two `@State`
  properties fewer.
- Nine new tests in `LobbyLifecycleTests`.
- Compared with today's other pull requests: Q19 adds two properties
  seven lines below the two removed here and changes the timer
  blocks, U20 and U21 each change one call in `body`. All six of
  today's branches were merged together in a scratch copy without
  conflict, and nothing in the merged `LobbyView.swift` uses a name
  that another branch removed.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby:
  - Host taps "Closing Time" twice: the lobby closes; while the
    request runs the buttons are off.
  - A member taps "Leave Lobby" twice: back in the hub.
  - Host deletes the lobby while the member has it open: within 30
    seconds the member sees "This lobby was deleted by its host.",
    once, and "OK" leads back to the hub.
  - The host's own phone shows no such alert when deleting.
- Backlog: the line for part 23. Q2 itself stays open.
- Next for Q2: quick add (`lockScreenAccessToken`,
  `lastCustomPreset`, `isQuickAddWidgetEnabled`,
  `shouldUseManualDrinkAsWidgetCustom`), then drinks and the load.
