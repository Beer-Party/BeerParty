# 2026-12-30: Q20 part 3, the position requests have their own file

- Before: `LobbyBackendService.swift` (974 lines) held the requests
  about positions between the roster and the drink reads, and the BAC
  write after them.
- Now: `fetchLocationSharingSettings`, `upsertMemberLocation`,
  `clearMemberLocation`, `clearedLocationValues`,
  `fetchMemberPositions` and `upsertMemberBAC` are in
  `Features/Lobby/Services/LobbyBackendService+Location.swift`, as an
  extension, like `+Events` and `+Motions`. The lines were cut out by a
  script and written to the new file as they were, comments included.
- One line of the main file changed besides: the date formatter
  `iso8601WithFractionalSeconds` lost the word `private`, because
  `clearedLocationValues` reads it from the other file. Its body is
  unchanged. No row type had to move: the four types these requests use
  already live in `Lobby.swift`, `LocationSharingRead.swift` and
  `MemberPositions.swift`.
- `LobbyBackendService.swift` is 879 lines. No request and no name
  changed.
- No new unit tests: nothing but the place of the code changed. The
  build and the existing tests (`ClearedLocationValuesTests` among
  them) are the check.
- Backlog: the line for part 2 (#204, left out then to keep it from
  conflicting with #201) is added here together with the line for
  part 3.
- No other pull request was open on this file when the branch was cut.
- Verified: build and unit tests in CI.
- Human check: none beyond the usual look at the lobby after merging
  (switch sharing on, see the own pin, switch it off); nothing a user
  sees changes.
- Next parts, one per run: (4) drinks; (5) joining, making, closing,
  leaving and deleting.
