# 2026-12-17: Q2 part 22, location sharing leaves LobbyView

- The location group named in the log of part 17. #160 (which added
  `isLeavingLobby` to it) is merged, so nothing was in the way.
- Before: eight properties in `LobbyView`
  (`currentUserShareForeground`, `currentUserShareBackground`,
  `hasLocationSettings`, `hasEndedLocationSharing`, `isLeavingLobby`,
  `isSharingPausedAfterHome`, `lastOwnLocationUploadAt`,
  `reportsNextLocationFailure`), and in the view the rules that join
  them: which of four things happens to the tracking, that the
  position is cleared once per sharing, that only the first upload
  after switching on reports a failure, what "Made it home" and
  "Leave Lobby" do to the sharing.
- Now: one value, `LobbyLocationSharing`
  (`Features/Lobby/LobbyLocationSharing.swift`), made like
  `LobbyMotionList` and `DrinkCorrection`: no UI, no network, no
  CoreLocation. `trackingStep(continuesLiveUpdates:)` answers
  `stopWithoutClearing`, `endSharing`, `start(allowsBackground:)` or
  `stopAndClear`; `beginEndingSharing()` / `endingSharingFailed()`
  hold the "cleared once" mark; `beginUpload(isResend:)` gives the
  origin of an upload and uses up the one reported failure;
  `madeItHome()`, `foregroundSwitchChanged()`, `beginLeaving()` and
  `leavingFailed()` are the events. The existing small functions
  (`OwnLocationUpload`, `MadeItHomeSharing`, `LobbyWriteOrigin`,
  `LocationSettingsLoad`) are used by it or next to it as before.
- `LobbyView` still starts and stops the tracking, sends every
  request and says the sentences. Kept in the view on purpose: the
  map itself (`mapPosition`, `locationRows`, `hasCenteredMap`).
- Nothing a user sees changes. The order of the checks in
  `refreshLocationTrackingState` is as before (leaving, then live
  updates over, then paused after home, then the switch), and
  `endLocationSharing` still does nothing while the user id is
  unknown.
- `LobbyView.swift` is 1,411 lines (was 1,458) and has seven `@State`
  properties fewer.
- Twenty-one new tests in `LobbyLocationSharingTests`.
- Compared with today's other pull requests: #170 changes the `catch`
  of `createMotion` in `LobbyView.swift`, about 90 lines above the
  first location function; all of today's branches were merged
  together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby:
  - Switch "Share my location in foreground" on: your pin appears on
    both phones. Switch it off: it goes within 20 seconds.
  - With the first switch off the second cannot be on; switching the
    first off puts the second off.
  - "Made it home" with sharing on: "... Your location is no longer
    shared.", the pin goes, the line under the switch says how to
    share again; off and on again shares again.
  - Pull down to refresh after "Made it home": sharing does not start
    again.
  - Leave the lobby with sharing on, join again with the code: no old
    pin of yours on the other phone.
- Backlog: the line for part 22. Q2 itself stays open.
- Next for Q2: quick add (`lockScreenAccessToken`,
  `lastCustomPreset`, `isQuickAddWidgetEnabled`,
  `shouldUseManualDrinkAsWidgetCustom`), then lifecycle, drinks and
  the load.
