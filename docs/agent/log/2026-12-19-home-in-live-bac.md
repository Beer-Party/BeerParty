# 2026-12-19: U20, the "Live BAC" list shows who is home

- Before: a "Made it home" was one line in the status banner on the
  phones that had the lobby open at that moment, replaced by the next
  message. Someone who opened the lobby later was told nothing, and
  nothing on the screen answered "is everybody home?".
- Now: a member who has sent "Made it home" has a small house and
  "Home" next to the name in the "Live BAC" list, for as long as the
  lobby is shown, also for someone who opens it afterwards. VoiceOver
  says "Anna, home" ("Anna, you, home" on the own line).
- How: `LobbyEventFeed.homeUserIDs(in:currentUserID:currentUserHasSent:)`
  reads the notices the screen has loaded anyway (`systemNotices`,
  from the prefixed rows and from `lobby_events`), `LiveBACRows.rows`
  takes the ids and sets `LiveBACRow.isHome`, `LiveBACSection` draws
  the mark. The sender's own line has it at once (from
  `hasSentMadeItHome`), not only when the row comes back with the next
  poll. The VoiceOver text is `LiveBACRow.accessibilityLabel`.
- No new request and no database change. The banner line is as
  before.
- Not changed: a member who went home and then left the lobby has no
  line, so no mark. "Made it home" can be sent once per lobby, so the
  mark does not go away again.
- Nine new tests (five in `LobbyEventFeedTests`, four in
  `LiveBACRowsTests`).
- `LobbyView.swift`: only the call of `LiveBACRows.rows` changes.
  Today's other branches change other parts of the file; all of
  today's branches were merged together in a scratch copy without
  conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby:
  - Phone A taps "Made it home": A's own line shows "Home" at once;
    phone B shows it on A's line within 30 seconds.
  - Close the lobby screen on B and open it again: the mark is still
    there.
  - A long nickname: the name is cut, "Home" and the value stay
    readable.
  - VoiceOver on the line reads the name, "home" and the value.
- Backlog: U20 ticked.
