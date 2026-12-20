# 2026-12-20: Q2 part 24, the BAC write's memory leaves LobbyView

- Not quick add, which the log of part 23 names as next: Q19's pull
  request #178 is still open and reads `isQuickAddWidgetEnabled` in
  `LobbyView`; moving that name into a value would merge without a
  conflict and then not build. So a small group from "drinks and the
  load": when this member's own BAC is written to the server.
- Before: two properties in `LobbyView` (`lastBacSyncedAt`,
  `lastBacSyncedValue`), and in `syncCurrentUserBACIfNeeded` the two
  rules with their numbers: a timed write waits 240 seconds after the
  last one that worked, and is left out while the value has moved by
  less than 0.005.
- Now: one value, `BACUpload` (`Features/Lobby/BACUpload.swift`), made
  like `LobbyMotionList` and `LobbyLocationSharing`: no UI, no network.
  `mayBeDue(at:forced:)` is asked before the BAC is worked out (as
  before, so a timer that comes too early costs nothing),
  `isWorthSending(_:forced:)` with the value, `sent(_:at:)` after a
  write that worked. A forced write (after a drink was added, changed
  or deleted, after the load or a refresh) passes both, as before.
- `LobbyView` still works the value out, sends the request and says
  the sentence when a forced write fails.
- Nothing a user sees changes, and no request is sent that was not
  sent before.
- `LobbyView.swift` is 1,415 lines (was 1,421) and has one `@State`
  property fewer.
- Fifteen new tests in `BACUploadTests`.
- `BACKLOG.md` is not changed in this pull request. The line for part
  24 belongs directly under the line for part 23, and that line only
  exists in #182; a line added here at the same place would conflict
  with it. A later run adds "Part 24" to Q2 once #182 and this one
  are merged. Q2 itself stays open either way.
- Compared with the open pull requests: #182 changes line 35 and
  lines 65 to 66 of `LobbyView.swift` (here: 29 to 30) and the
  delete function that ends about 15 lines above
  `syncCurrentUserBACIfNeeded`; #178 calls that function and does not
  change it. This branch was merged with all six open branches in a
  scratch copy without conflict, and nothing in the merged
  `LobbyView.swift` uses the two removed names.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby (only if you want to; the
  upload is read by nobody yet, see S14):
  - Add a drink: no "Couldn't update your BAC for the lobby" appears
    with a normal connection.
  - In flight mode, add a drink: the message about the drink appears,
    and no BAC message returns every five minutes afterwards.
- Next for Q2: the "Part 24" line in the backlog, then quick add
  (`lockScreenAccessToken`, `lastCustomPreset`,
  `isQuickAddWidgetEnabled`, `shouldUseManualDrinkAsWidgetCustom`)
  once #178 is merged or closed, then drinks and the load.
