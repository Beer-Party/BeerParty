# 2026-12-21: Q2 part 25, "Made it home" being sent leaves LobbyView

- Not quick add, which the logs of parts 23 and 24 name as next: Q19's
  pull request #178 is still open and reads `isQuickAddWidgetEnabled`
  in `LobbyView`. Not the drink cursor either: `lastDrinkCursor` is the
  line directly under the two that #183 changes. So the next small
  group that no open pull request touches: this member's "Made it
  home".
- Before: two properties in `LobbyView` (`isSendingMadeItHome`,
  `hasSentMadeItHome`) and, in `sendMadeItHome` and
  `loadLobbyAnalytics`, the rules that join them: no second send, no
  send while one is on its way, and a load never takes "sent" back.
- Now: one value, `MadeItHomeSend`
  (`Features/Lobby/MadeItHomeSend.swift`), made like `BACUpload` and
  `LobbyMotionList`: no UI, no network. `maySend` is asked first,
  `loaded(found:)` after the lobby load, `begin()` when the request
  starts, `sent()` when it worked, `finish()` when it is over.
- `LobbyView` still sends the request, ends the location sharing and
  says the sentences. The order in `sendMadeItHome` is as before:
  nickname, then "already said or on its way", then the five-hour
  window (which is the only one of the three that says something).
- Nothing a user sees changes, and no request is sent that was not
  sent before.
- `LobbyView.swift` is 1,420 lines (was 1,421) and has one `@State`
  property fewer.
- One name stays in the view on purpose, now read-only:
  `hasSentMadeItHome` gives `madeItHome.hasSent`. #177 (still open)
  reads that name for the Live BAC list; without it, #177 and this
  pull request would each merge without a conflict and then not build
  together. The first scratch merge showed exactly that.
- Eleven new tests in `MadeItHomeSendTests`.
- `BACKLOG.md` is not changed in this pull request, as for part 24.
  The line for part 25 belongs under the lines for parts 23 and 24,
  and the line for part 23 only exists in #182; a line added here at
  the same place would conflict with it. A later run adds parts 24
  and 25 to Q2 once #182, #183 and this one are merged. Q2 itself
  stays open either way.
- Compared with the open pull requests: #182 changes
  `isLifecycleActionLoading:` in the `LobbyActions.Situation` call,
  two lines under the one line changed here (one unchanged line lies
  between), and nothing else near; #177, #178, #179 and #183 change
  other parts of `LobbyView.swift`. This branch was merged with all
  eight open branches in a scratch copy without conflict; in the
  merged `LobbyView.swift` nothing uses `isSendingMadeItHome`, and
  `hasSentMadeItHome` is only read.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone, in a lobby:
  - Tap "Made it home": the banner says "... is safely at the fortress
    of dreams.", and the button gives way to "You made it home".
  - Leave the lobby screen and open it again: still "You made it
    home", no button.
  - In flight mode, tap "Made it home": the message that it could not
    be sent appears and the button is still there; with a connection
    it then works.
- Next for Q2: the "Part 24" and "Part 25" lines in the backlog, then
  quick add (`lockScreenAccessToken`, `lastCustomPreset`,
  `isQuickAddWidgetEnabled`, `shouldUseManualDrinkAsWidgetCustom`)
  once #178 is merged or closed, then drinks and the load.
