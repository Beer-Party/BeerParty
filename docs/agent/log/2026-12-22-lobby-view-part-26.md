# 2026-12-22: Q2 part 26, the map's rows leave LobbyView

- Not quick add, which the logs of parts 23 to 25 name as next: Q19's
  pull request #178 is still open and reads `isQuickAddWidgetEnabled`
  in `LobbyView`. Not the drink cursor (directly under the lines #183
  changes) and not `lobbyClosedAt` (directly above the line #182
  removes). So the next small group that no open pull request
  touches: the positions the map draws.
- Before: two properties in `LobbyView` (`locationRows`,
  `hasCenteredMap`) and, in `visibleLocationRows`,
  `refreshMemberLocations`, `frameVisibleMembers` and
  `sendMadeItHome`, the rules around them: a pin is shown for five
  minutes, the map moves to the members by itself once, the own pin
  goes at once after "Made it home".
- Now: one value, `MemberMapRows`
  (`Features/Lobby/MemberMapRows.swift`), made like `MadeItHomeSend`
  and `LobbyMotionList`: no UI, no network. `loaded(_:)` after a
  refresh, `visible(now:)` and `coordinates(now:)` for drawing and
  framing, `wantsCentring` and `centred()` for the one move by
  itself, `remove(userID:)` for the own pin.
- `LobbyView` still sends the request, moves the map
  (`mapPosition` stays a `@State` there, the map view binds to it)
  and decides when. `visibleLocationRows` and `frameVisibleMembers`
  keep their names, so the lines that #179 changes next to
  `onRecentre:` are untouched.
- Nothing a user sees changes, and no request is sent that was not
  sent before. The five minutes are now a named constant,
  `MemberMapRows.freshFor`.
- `LobbyView.swift` is 1,419 lines (was 1,421) and has one `@State`
  property fewer.
- Sixteen new tests in `MemberMapRowsTests`.
- `BACKLOG.md` is not changed in this pull request, as for parts 24
  and 25. The line for part 26 belongs under the line for part 23,
  which only exists in #182; a line added here at the same place
  would conflict with it. A later run adds parts 24, 25 and 26 to Q2
  once #182, #183, #185 and this one are merged. Q2 itself stays open
  either way.
- Compared with the open pull requests (their diffs, not a guess):
  #185 changes `hasSentMadeItHome = true`, eight lines above the
  `remove(userID:)` line; #179 adds five lines above `onRecentre:`,
  which this pull request does not change; #178's nearest change is
  sixteen lines above `visibleLocationRows`. This branch was merged
  with all ten open branches in a scratch copy without conflict; in
  the merged `LobbyView.swift` nothing uses `locationRows` or
  `hasCenteredMap`.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone, in a lobby with location sharing on, on
  two phones:
  - Open the lobby: the map moves to the members once. Drag the map
    away and wait for a refresh (20 seconds): it stays where you put
    it. The re-centre button brings it back.
  - Switch sharing off on the other phone: its pin is gone from this
    phone after about five minutes at the latest.
  - Tap "Made it home" with sharing on: your own pin goes at once.
- Next for Q2: the "Part 24" to "Part 26" lines in the backlog, then
  quick add once #178 is merged or closed, then drinks and the load.
