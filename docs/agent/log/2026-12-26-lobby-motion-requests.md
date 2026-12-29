# 2026-12-26: Q20 part 2, the motion requests have their own file

- Before: `LobbyBackendService.swift` (1,450 lines) held the five
  requests about motions (`createMotion`, `fetchMotions`,
  `castMotionVote`, `closeExpiredMotions`,
  `notifyMotionArrivalIfNeeded`) between "Made it home" and the load,
  their helper `motionFromRow` further down, and their three row types
  (`LobbyMotionRow`, `LobbyMotionVoteRow`, `MotionNotificationRow`) at
  the end.
- Now: all of that is in
  `Features/Lobby/Services/LobbyBackendService+Motions.swift`, as an
  extension, like `LobbyBackendService+Events.swift`. The lines were
  moved as they were (compared with the old file: identical); the three
  row types stay `private`, now to the new file.
- Two helpers in the main file lost the word `private`, because the
  moved code calls them from another file: `recordLobbyEvent` and
  `parsePostgresTimestamp`. Their bodies are unchanged. Nothing else in
  the main file changed.
- `LobbyBackendService.swift` is 1,207 lines here (about 1,015 once
  part 1, #201, is merged too). No request and no name changed.
- No new unit tests: nothing but the place of the code changed. The
  build and the existing tests are the check.
- Open pull requests on the same file: #201 (part 1, removes the types
  at the top), #197 and #198 (positions and the sharing settings). None
  of them changes a line that moved or a line next to one; this branch
  was merged with all three in a scratch copy without conflict. #192
  (B45 step 1) is a migration file only; its later app step will change
  `createMotion` in the new file.
- Verified: build and unit tests in CI.
- Human check: none needed beyond the usual look at the lobby after
  merging (propose a motion, vote, see it close); nothing a user sees
  changes.
- Backlog: not edited. The line for part 2 would be added right under
  the line for part 1 that #201 adds, and the two pull requests would
  then conflict. The next Q20 pull request after #201 is merged adds
  it: "Part 2, 2026-12-26: motions moved to
  `LobbyBackendService+Motions.swift`, unchanged."
- Next parts, one per run: (3) positions and the BAC write, after #197
  and #198 are merged; (4) drinks; (5) joining, making, closing,
  leaving and deleting.
