# 2026-12-30: B47, a second tap on a Lock Screen button adds no second drink

- Before: `QuickAddDrinkIntent.perform` asked whether the lobby is open
  (up to 6 seconds) and then sent the drink (up to 12 seconds). The
  button looks the same all that time, and every further tap ran the
  intent again: one more row in `drinks` per tap.
- Now: `QuickAddRepeat` in `LockScreenQuickAdd.swift` (shared by app and
  widget). The intent writes "this button, at this moment" into the app
  group's defaults before it sends anything. The same button again
  within five seconds (`QuickAddRepeat.window`) answers "Beer was just
  added." and sends nothing. Another button is never a repeat.
- When the drink could not be sent (offline, sign-in expired, lobby
  closed or deleted) the note is taken away again, so "try again" works
  at once. A newer note from another button is left alone.
- The note holds the button's id and a time, nothing about the account
  or the lobby. It stays in the defaults after the lobby ends; after
  five seconds it means nothing.
- Known limit: two taps so close that the second run reads the note
  before the first has written it (a few milliseconds) still add two
  drinks. The answers themselves are dialogs, which the Lock Screen may
  not show at all (U26, still open); this change does not depend on the
  sentence being seen.
- The app's own quick-add buttons are untouched (`isSubmitting` already
  switches them off).
- Tests: `QuickAddRepeatTests` (first tap, same button inside and after
  the window, another button, clock set back, custom button, the note
  read back, forgetting, no store, no account data in the note).
- Verified: build and unit tests in CI. Not tried on a device.
- Human check, on a phone with a lobby open and the Lock Screen
  buttons on: tap "Beer" twice quickly, unlock, and see one beer in
  "Drink History". Tap "Beer", wait ten seconds, tap again: two beers.
  Tap "Beer" then "Water" at once: one of each. In flight mode tap
  "Beer" twice a few seconds apart, switch flight mode off and tap
  again: one beer.
- No database change.
