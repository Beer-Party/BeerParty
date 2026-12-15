# 2026-12-15: B42, pull-to-refresh in the lobby runs in a task of its own

- The bug (found by reading, not reproduced): `LobbyView` ran
  `loadLobbyAnalytics` directly in `.refreshable`. SwiftUI may cancel
  the task of a refresh when the view is drawn again, and this load
  changes the screen's state at its first line and after every step.
  A cancelled request fails, the status line says "Couldn't load the
  lobby. Please try again." with a working connection, and what came
  after the cancelled step keeps its old state.
- Now, two small changes:
  - `.refreshable` wraps the load in a task of its own, the same line
    the hub has had since its own fix (`PreLobbyView`). The spinner
    still stays until the load is done.
  - `UserFacingError.isCancellation` knows a request that was called
    off (`CancellationError`, `URLError.cancelled`, also as an
    `NSError`). `loadLobbyAnalytics` stays silent for it. That is left
    for the first load of the screen, whose task ends when the screen
    goes away: leaving a lobby while it loads no longer writes
    "Couldn't load the lobby" into a screen that is closing.
- Other callers of `UserFacingError.message` are unchanged; they run
  in tasks of their own already.
- Tests: three more in `UserFacingErrorTests`: a cancelled task and a
  cancelled request are cancellations; offline, a timeout, one of the
  app's own errors and the same number in another error domain are
  not.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - In an open lobby, pull down five or six times, also while the
    list is still moving: the spinner goes away each time and the
    status line never says "Couldn't load the lobby".
  - Flight mode, pull down: "Couldn't load the lobby. You seem to be
    offline. ..." is still shown.
  - Open a lobby and go straight back while it loads; open it again:
    no error line.
- Backlog: B42 ticked.
