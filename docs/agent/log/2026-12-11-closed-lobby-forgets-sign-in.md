# 2026-12-11: B37, a lobby found closed from the Lock Screen forgets the saved sign-in

- The bug (small): when a Lock Screen drink button found its lobby
  closed, it took the buttons away but left the saved quick-add context
  in the app group. That context holds the user's access token. Only
  the "lobby deleted" case removed it. The token runs out within the
  hour, and the context went the next time the app opened that lobby or
  the user signed out.
- Now the closed case removes the context too. "What to do for each
  lobby state" is one small function, `LobbyQuickAddStep.step(for:)`, in
  `LockScreenQuickAdd.swift` (which both the app and the widget see):
  open or no answer: send the drink; closed or deleted: forget the
  sign-in, end the buttons, show the sentence for that case.
  `QuickAddDrinkIntent.perform` has one branch for it instead of two.
- The sentences on the Lock Screen are the same as before.
- The custom drink of the lobby is kept, as before (it is stored apart
  from the context and holds no account data).
- B32's pull request (#133), which this item had to wait for, is merged.
- Tests: `LobbyQuickAddStepTests` (five).
- Verified: build and unit tests in CI. CI cannot press a Lock Screen
  button.
- Human check on a device:
  - Lobby with "Lock Screen Quick Add" on. Close the lobby from a second
    phone (or as host on the web), lock the first phone without opening
    the app, tap a drink button: "This lobby is closed. Drinks can no
    longer be added.", and the buttons go.
  - Open the app afterwards: nothing unusual; in another open lobby
    quick add can be switched on as before.
- Backlog: B37 ticked.
