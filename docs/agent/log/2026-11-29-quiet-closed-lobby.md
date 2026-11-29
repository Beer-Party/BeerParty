# 2026-11-29: Q10, a lobby that closed long ago is left in peace

- Before: opening last week's lobby from "Your Lobbies" started the same
  30-second timer as a live one. Drinks, members and locations stopped by
  themselves, but the lobby's status (one request) and its motions (two
  requests) were asked for every 30 seconds for as long as the screen was
  open, although nothing in such a lobby can change.
- Now: the timer asks for status and motions only while it can matter:
  - the lobby is open, or
  - it closed less than five hours ago (the same window in which drinks,
    locations and "Made it home" still run), or
  - a motion is still shown as open for voting, so that it gets its result;
    after that the asking stops.
- The decision is `LobbyPolling.shouldPollStatusAndMotions`. The older rule
  "do the live updates still run" moved next to it as
  `LobbyPolling.liveUpdatesContinue`; `LobbyView.shouldContinueLiveUpdates`
  now calls it and behaves as before.
- Unchanged: the first load when the screen opens, and pull-to-refresh,
  which reloads everything, the status and the motions included.
- Known and accepted (it is what the backlog item describes): if the host
  deletes a lobby that closed more than five hours ago while another member
  has it open, that member's screen notices at the next pull-to-refresh or
  the next action, not within 30 seconds.
- Not part of this: the Lock Screen token is still looked at every 30
  seconds; that makes no request of its own.
- Tests: `LobbyPollingTests`.
- Verified: build and unit tests in CI. This workspace cannot run the app.
- Human check on a device:
  - An open lobby: a second phone's new drink, a new motion and "Closing
    Time" still arrive within about 30 seconds.
  - A lobby closed a few minutes ago: "Made it home" from another phone
    still arrives.
  - A lobby from a previous day: it opens and shows its graph and history
    as before; pull-to-refresh works.
- Backlog: Q10 ticked.
