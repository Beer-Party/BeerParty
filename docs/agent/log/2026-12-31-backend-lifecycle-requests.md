# 2026-12-31: Q20 part 5, joining, making, leaving and deleting have their own file

- Before: `LobbyBackendService.swift` (974 lines) began with the
  requests for the invite code, joining and making a lobby, and held
  leaving and deleting further down, between closing and the drinks.
- Now: `fetchInviteCode`, `joinLobby`, `createLobby` with its three
  private helpers (`lobbiesHolding`, `hasNoMembers`,
  `removeHalfMadeLobby`), `leaveLobby` and `deleteLobby` are in
  `Features/Lobby/Services/LobbyBackendService+Lifecycle.swift`, as an
  extension, like `+Events` and `+Motions`. The three row types only
  they use (`LobbyInviteCodeRow`, `LobbyCodeHolderRow`, `LobbyJoinRow`)
  moved with them and are still `private`. The lines were cut out by a
  script and written to the new file as they were, comments included;
  a count of every line before and after shows no other difference.
- Two lines of the main file changed besides, each lost the word
  `private`: `ensureCurrentUserBACParams` (joining and making call it
  from the other file) and the row type `LobbyMetaRow` (`deleteLobby`
  reads it there, the closing requests read it here). Their bodies are
  unchanged.
- Part 5 is not complete: **closing stays in the main file**
  (`fetchLobbyMetaAndApplyExpiry`, `closeLobby`). `closeLobby` reads
  the date formatter `iso8601WithFractionalSeconds`, which is `private`
  on `main`; #208 (part 3, still open) takes that word off the same
  line. Moving `closeLobby` today would have meant changing that line
  here too. `fetchLobbyMetaAndApplyExpiry` is called by the drink and
  motion requests as well and may stay for good.
- `LobbyBackendService.swift` is 662 lines on this branch. No request
  and no name changed.
- No new unit tests: nothing but the place of the code changed. The
  build and the existing tests are the check.
- `BACKLOG.md` is not changed here. The line for this part belongs
  right under the lines that #208 adds to Q20, and writing it now would
  make the two pull requests conflict (as #204 did for #201). The next
  run that touches Q20 adds it. Q20 stays unticked: the drinks (part 4)
  and `closeLobby` are left.
- Checked against #208: this change was put on top of that branch in a
  scratch copy and merged without conflict. No other open pull request
  touches the file.
- Verified: build and unit tests in CI.
- Human check on a phone, after merging: make a lobby, join it from a
  second phone with the code, leave it there, delete it on the first.
  Nothing a user sees changes.
- Next for Q20: part 4 (drinks) once #208 is merged (the drink reads
  sit between the lines it removes), then `closeLobby`.
