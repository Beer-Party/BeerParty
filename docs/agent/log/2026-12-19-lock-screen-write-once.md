# 2026-12-19: Q18, the Lock Screen buttons are written only when something changed

- #174 (B43's first step) is merged, so this could start.
- Before: while quick add was on, every refresh of the motions (every
  30 seconds) saved the context to the shared `UserDefaults` again
  and sent `Activity.update` with a new time and a new stale date,
  also when token, custom button and motion were the ones already
  saved: about 120 updates an hour. iOS counts a Live Activity's
  updates and may slow them down, and the one that matters (a new
  motion's "Aye" and "Neigh") is then the one that waits.
- Now: `LobbyLiveActivityService.updateContext` compares what it is
  asked to save with the saved context
  (`QuickAddContextWrite.saysTheSame`: lobby, name, user, token,
  server address and key, custom button, motion id, motion text,
  "show the vote"). When all are equal nothing is saved, and a
  running activity is sent an update only when its stale date is less
  than an hour away (`QuickAddContextWrite.updatesActivity`), so
  about once an hour instead of 120 times.
- A difference from the item's wording: the hourly renewal looks at
  the running activity's own stale date, not at the time of the last
  save. The widget saves the context too (after a vote from the Lock
  Screen) without moving the stale date, so the time of the last save
  does not say when the date passes.
- B43's first step is kept: the list of activities is still looked at
  on every call, so an activity that iOS has ended is still replaced
  within 30 seconds, an activity of another lobby is still ended, and
  with none running a new one is started. Only the update of a
  running one with nothing new is left out.
- The vote from the Lock Screen: the widget saves "do not show the
  vote" itself. The comparison is with the saved context, so the
  app's next request (which says the same, the vote being in the list
  by then) writes nothing and the buttons stay hidden. A request made
  before the app has read the vote still says "show" and is written,
  as before this change.
- New file `Features/Lobby/QuickAddContextWrite.swift`; thirteen new
  tests in `QuickAddContextWriteTests`.
- `LobbyView.swift` is not touched. All of today's branches were
  merged together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone; a Live
  Activity cannot be tested in CI at all.
- Human check on a phone, quick add on in an open lobby:
  - The buttons appear when the switch goes on, and add a drink.
  - Add a drink in the form with "use as custom button" on: the
    custom button on the Lock Screen changes at once.
  - A second phone opens a motion: "Aye" and "Neigh" appear on the
    Lock Screen within 30 seconds. Vote there: they go and stay away.
  - Leave the lobby screen open for more than an hour (token renewal)
    and add a drink from the Lock Screen: it still works.
- Backlog: Q18 ticked.
