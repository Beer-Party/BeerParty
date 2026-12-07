# 2026-12-05: Q13, the database's times are read in one place

- Backlog item Q13. The same "try with fractions of a second, then
  without" lines were written out five times: in the hub
  (`PreLobbyView.parseLobbyTimestamp`), for the Lock Screen buttons
  (`LobbyOpenState.parseTimestamp`), in `LobbyEventFeed`, in
  `LobbySystemEvent` and in `LobbyBackendService.parsePostgresTimestamp`.
  Four of them built new formatters on every call; the hub did so for
  every row at every reload.
- New `DatabaseTimestamp.date(from:)` in `LockScreenQuickAdd.swift` (the
  file that the app and the widget both compile). It keeps its two
  formatters and builds them once. The five places call it.
- The small functions around it keep their names
  (`parseLobbyTimestamp`, `parsePostgresTimestamp`,
  `LobbyEventFeed.parseTimestamp`), so the lines that use them did not
  change. `LobbyBackendService` loses its formatter without fractions,
  which only the reading used; the one with fractions stays for writing.
- Nothing behaves differently: the same two formats are tried in the same
  order everywhere.
- Tests: `DatabaseTimestampTests`, eight tests: without fractions, `Z`,
  three and six digits of fractions, another time zone, rubbish gives nil,
  and a time the app writes is read back. The existing tests of the four
  callers that can be tested still run against the shared function.
- Other open pull requests on the same files: #111 changes lines 409 to
  428 of `LobbyBackendService.swift` and the list building in
  `PreLobbyView.swift`; this one changes lines 1133 and below and the
  parsing function further down. #106 changes `signOut` in
  `PreLobbyView.swift`, 80 lines above. Checked with trial merges: no
  conflict.
- Verified: build and unit tests in CI.
- Human check on a device: nothing new to see. If anything, "Your
  Lobbies" still shows each past lobby's date, a closed lobby still says
  when it closed, and the Lock Screen beer button still adds a drink.
- Backlog: Q13 ticked.
