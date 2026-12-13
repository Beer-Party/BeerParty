# 2026-12-13: Q2 part 19, the form for a new motion leaves LobbyView

- What is left of Q2 is the state of the lobby screen and its loading
  code, one group per run (see the logs of parts 17 and 18). Yesterday's
  log named the motions group as next. It is the largest, so this is its
  first half: the form for a new motion. The list of motions, the votes
  and the refresh stay for another run.
- Before: three properties in `LobbyView` (`motionTargetText`,
  `motionDelayMinutes`, `isCreatingMotion`) and, in `createMotion`, four
  checks with their sentences in front of the request.
- Now: one value, `MotionProposal`
  (`Features/Lobby/MotionProposal.swift`), made like
  `TwoTapConfirmation`: no UI, no network. `begin` answers a tap on
  "Create Motion" with "refused, say this", "nothing typed" or "send
  this"; the lobby screen sends it and reports back with `created` and
  `finish`.
- Nothing a user sees changes: same sentences in the same order, the
  field is emptied only when the motion was created, the minutes stay,
  and "Creating..." stays until the list has been read again.
  `MotionsSection` is untouched (the open pull request #149 changes
  two colours in it).
- Nine new tests in `MotionProposalTests`: the empty form with 15
  minutes; a destination is sent trimmed; a closed lobby, another open
  motion and an unknown nickname each refuse with their sentence; the
  closed lobby is named first; only spaces are "nothing typed"; a
  created motion empties the field, keeps the minutes and keeps the
  button off until `finish`; a failed request keeps the words.
- Open pull requests that change `LobbyView.swift` (#142, #145, #152)
  were compared line by line: none is at or next to these lines, so
  the four can be merged in any order.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - Open lobby, "Motions": type a place, choose "30 min", tap "Create
    Motion". "Creating..." for a moment, then "Motion opened for
    voting.", the field is empty, the picker still says 30 min, and
    the motion is under "Active Motion".
  - With that motion open, the button is greyed out and "One active
    motion at a time." is shown.
  - Flight mode, type a place (once no motion is open), tap "Create
    Motion": an error line, and the words are still in the field.
- Backlog: `BACKLOG.md` is not changed in this pull request. The line
  "Part 19" belongs right after "Part 18", and that line is added by
  the open pull request #152 at the same place; a second insertion
  there would make the two conflict. A run after #152 is merged adds:
  "Part 19, 2026-12-13: the form for a new motion moved to
  `MotionProposal`, with unit tests; three `@State` properties became
  one." Q2 itself stays open.
- Next for Q2: the rest of the motions group (`motions`,
  `isRefreshingMotions`, `motionVoteInFlightID`, `castMotionVote` to
  `resolveAndNotifyMotionsIfNeeded`), then location once #142 is
  merged and quick add once #145 is.
