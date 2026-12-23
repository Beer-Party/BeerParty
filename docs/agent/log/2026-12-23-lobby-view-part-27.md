# 2026-12-23: Q2 part 27, the banner's words for an announcement leave LobbyView

- Why this group: quick add still waits for Q19's pull request #178,
  the drink cursor lies under the lines #183 changes and
  `lobbyClosedAt` above the line #182 removes (see the logs of parts
  23 to 26). What no open pull request touches: the sentences the
  banner shows for "lobby closed", "motion due" and "made it home".
- Before: `announceNewSystemNotices` in `LobbyView` wrote the three
  sentences itself; "Motion time: Head towards ..." stood a second
  time in `resolveAndNotifyMotionsIfNeeded` (the phone that announces
  a due motion), and "... is safely at the fortress of dreams." a
  second time in `MadeItHomeSharing.confirmation` (the sender).
- Now: `LobbyAnnouncement.message`
  (`Features/Lobby/LobbyAnnouncementWords.swift`) holds each sentence
  once, and the three places ask it. In a file of its own, not in
  `LobbyEventFeed.swift` next to the enum: #177 changes that file and
  its tests.
- Nothing a user sees changes: the same words in the same cases, and
  a lobby closing still sets the closing time and "closed" before the
  banner is written.
- `LobbyView.swift` is 1,415 lines (was 1,421). No `@State` property
  moved this time.
- Six new tests in `LobbyAnnouncementWordsTests`: the three
  sentences, that the sender of "Made it home" reads the sentence the
  other phones show, and the feed's fallbacks ("Member", "the
  destination") as whole sentences.
- `BACKLOG.md` is not changed in this pull request, as for parts 24
  to 26: the line for part 27 belongs under the line for part 23,
  which only exists in #182. A later run adds parts 24 to 27 to Q2
  once #182, #183, #185, #187 and this one are merged. Q2 itself
  stays open either way.
- Compared with the open pull requests (their diffs, not a guess):
  the nearest changes in `LobbyView.swift` are #182 at line 787
  (this one ends at 753) and #185 at line 599; nothing is near line
  945. No open pull request changes `MadeItHomeSharing.swift`. This
  branch was merged with all twelve open branches in a scratch copy
  without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone, with two phones in one lobby:
  - Tap "Made it home" on one: both banners read "<name> is safely
    at the fortress of dreams." (the sender's adds "Your location is
    no longer shared." when sharing was on).
  - Let a passed motion come due: "Motion time: Head towards
    <destination>." on both.
  - "Closing Time" on the host's phone: the guest's banner reads
    "Lobby closed. Live BAC and location updates end in 5 hours."
    within 30 seconds.
- Next for Q2: the "Part 24" to "Part 27" lines in the backlog, then
  quick add once #178 is merged or closed, then drinks and the load.
