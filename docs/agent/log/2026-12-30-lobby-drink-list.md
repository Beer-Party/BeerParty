# 2026-12-30: Q2 part 29, the drink list moved out of LobbyView

- Before: `LobbyView` kept three `@State` properties for the drinks:
  `drinks` (what is shown and counted), `lastDrinkCursor` (where the
  30-second refresh goes on asking from) and `isSubmitting` (a drink of
  this member is on its way), and changed them in seven places: the
  load, adding, editing, deleting, the refresh, the full reload, and
  the check "is a drink request running".
- Now: one value, `LobbyDrinkList` (`Features/Lobby`), with
  `shown`, `cursor` and `isAdding`, and one method per event:
  `loaded(rows:now:)`, `beginAdding()` / `finishAdding()`, `added`,
  `updated`, `removed(id:)`, `refreshed(with:)` and
  `reloaded(shownBefore:fetched:)`. It leaves the prefixed rows ("Made
  it home", "lobby closed", "motion due") out of the list itself, so
  the view's wrapper `isSystemEvent` is gone. `DrinkListReload` is used
  as before, now from inside the list.
- Behaviour is meant to be the same, line for line: same sorting, the
  cursor stays put after an own drink (B33), an empty refresh changes
  nothing, a reload the list has moved on from is dropped.
- `LobbyView.swift` is 1,473 lines with 32 `@State` properties (1,483
  and 34 before).
- Tests: `LobbyDrinkListTests`, 17 cases, one or more per method.
- No other pull request was open on `LobbyView.swift` when the branch
  was cut; the other pull requests of today do not touch it.
- Verified: build and unit tests in CI. Not tried on a device.
- Human check on a phone, in an open lobby: add a drink with a quick
  button and one with the form ("When: 30 minutes ago"): both appear in
  "Drink History" in order of time, and the buttons are off while one is
  being sent. Edit a drink, delete a drink: the BAC and the graph
  follow. With a second phone: a drink added there appears here within
  30 seconds, once; a drink edited or deleted there follows within two
  minutes.
- Left of Q2: the load itself (`loadLobbyAnalytics` and what it sets).
