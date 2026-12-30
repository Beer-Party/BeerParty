# 2026-12-30: U27, the hub is read again when the app comes back

- Before: `PreLobbyView` loaded "Your Lobbies" when it appeared and on
  pull-to-refresh only. Left on the hub in the evening and opened the
  next day, it showed yesterday's lobby as "ACTIVE" with yesterday's
  member count; a lobby closed or deleted meanwhile looked open, and a
  changed profile photo stayed the old one.
- Now: the hub looks at `scenePhase`. When the app becomes active and
  the last load started a minute or more ago
  (`HubReload.isDue(lastLoadedAt:now:)`, `HubReload.minimumAge`), it
  runs `loadInitialData()` again, the same load as pull-to-refresh. A
  failed load keeps what is shown, as before (B13, B39).
- Not while a lobby is open on top of the hub: the lobby screen has its
  own catching up, and the hub loads again when it reappears.
- `lastLoadedAt` is set when a load starts, by every caller of
  `loadInitialData()` (appearing, pull-to-refresh, coming back), so
  none of them is followed by a second load right away.
- No new request and no database change.
- Tests: `HubReloadTests` (never loaded, fresh, one minute, the next
  day, clock set back).
- Verified: build and unit tests in CI. Not tried on a device.
- Human check on a phone: with an open lobby, stay on the hub, close
  the lobby from a second phone (or wait for it to run out), go to the
  Home Screen for more than a minute and come back: the row turns into
  "Past lobby" without pulling down. Come back within a few seconds:
  nothing flickers. In flight mode, come back after a minute: the list
  stays and the line "Couldn't load your lobbies..." appears.
