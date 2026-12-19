# 2026-12-19: Q19, the lobby screen asks for little behind the lock screen

- Before: with "Share my location in background" on, the location
  updates keep the app running, and all four timers of the lobby
  screen went on firing in the pocket: status, member ids, motions,
  new drinks and events every 30 seconds, the other members'
  positions every 20 seconds (and once more after every upload of the
  own position), all drinks and the roster every two minutes, the BAC
  write every five. About twenty requests a minute for a screen
  nobody was looking at.
- Now: in the background a tick asks only for what the background
  needs: whether the lobby is still open (so that sharing ends when
  it closes), the own position and its re-send, and the motions while
  the Lock Screen buttons are on (they show the vote). That is two
  requests every 30 seconds at most, plus the own position.
  `LobbyPolling.mayRun(_:isInBackground:isQuickAddOn:)` decides, over
  a new list `LobbyPolling.Refresh` of the nine things the timers do.
- When the app is active again and something was left out, it is read
  once at that moment (`LobbyPolling.catchUp`: motions unless they
  were read all along, new drinks and events, the map, all drinks,
  the roster, the BAC), so the screen is not up to two minutes
  behind. A "made it home" or "lobby closed" that happened meanwhile
  is announced then.
- `LobbyView`: the four `onReceive` blocks ask `mayRunOnTimer`, and
  so does the map refresh after an upload of the own position. Two
  new `@State` values: `isInBackground` (set from `scenePhase`; the
  location callback and the timers' tasks outlive the view value they
  were made with, so they read state, not the environment) and
  `leftOutRefreshInBackground`. "Background" is `scenePhase ==
  .background`; while the app is only inactive (Control Centre, the
  app switcher) everything runs as before.
- Not changed: the timer that renews the Lock Screen buttons' token
  (it already runs only while quick add is on), pull-to-refresh, and
  everything in the foreground. Without background sharing iOS
  suspends the app as before and none of this runs.
- A consequence to know: a phone in the pocket without Lock Screen
  buttons no longer asks the database to close a motion whose time is
  up, and no longer writes "motion due". Any phone with the lobby
  open, or with the buttons on, still does, and so does this phone at
  the moment it is unlocked into the app. Once the file of S4 step 2
  is applied the database does it by itself.
- Six new tests in `LobbyPollingTests`.
- `LobbyView.swift`: the timer blocks, one `onChange`, two small
  functions before `canSendMadeItHome`, and three lines in
  `handleOwnLocationUpdate`. All of today's branches were merged
  together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone, and the
  number of requests was not measured.
- Human check on two phones in one open lobby, phone A with both
  location switches on:
  - Lock A for five minutes and walk a little: A's pin stays on B's
    map and moves.
  - Meanwhile add a drink on B. Unlock A into the app: the drink, the
    map and the list are up to date within a few seconds, not after
    two minutes.
  - Close the lobby on B while A is locked; unlock A: it says the
    lobby is closed.
  - With the Lock Screen buttons on at A: open a motion on B; within
    30 seconds A's Lock Screen shows "Aye" and "Neigh".
  - In Supabase's API request count, a locked phone A should now make
    a few requests a minute, not about twenty.
- Backlog: Q19 ticked.
