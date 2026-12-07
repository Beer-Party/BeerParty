# 2026-12-04: B29 (app part), a lobby that ran out is closed on every phone

- Backlog item B29, the first of its two parts. A lobby runs out 24 hours
  after it was made. Only the host's phone may mark it closed in the
  database, and nobody writes a closing note for it. So until now:
  - on a guest's phone the lobby screen said "closed" while the hub still
    showed the same lobby as "ACTIVE" with its member count;
  - no phone knew a closing time, so the five hours after closing in which
    "Made it home" works and the screen keeps updating (U12) never started.
- New `LobbyExpiry` (plain functions): has a lobby run out; does it count
  as open (the database says so and it has not run out); and when did it
  close (the closing note if there is one, otherwise the moment it ran
  out).
- Used in three places:
  - `LobbyBackendService.fetchLobbyMetaAndApplyExpiry`: the same 24-hour
    rule as before, now from `LobbyExpiry`. The host's phone still writes
    "closed" to the database as before.
  - `LobbyView`: the closing time comes from `LobbyExpiry.closedAt`, on
    loading and when the screen sees the lobby close while it is open. A
    lobby that ran out therefore closed at "made + 24 hours" on every
    phone, and "Made it home" and the live updates run until 29 hours.
  - The hub (`PreLobbyView`): a lobby older than 24 hours is listed as
    "Past lobby" with its date, whatever the database still says.
- Not changed: a lobby closed with "Closing Time" (it has its note); what
  the Lock Screen buttons do; anything in the database.
- Known limit, until the database part exists: once the host's phone has
  marked a run-out lobby as closed, the newer way of saving "Made it home"
  (`lobby_events`) is refused by the database rule, because there is no
  closing note. The older way of saving it is still written and read, so
  the message arrives. The database part (a function that closes run-out
  lobbies and writes the note, scheduled by an owner) removes this.
- Tests: `LobbyExpiryTests`, eleven tests: the 24-hour boundary, unknown
  and future creation times, the database saying "open" too long, the note
  winning, the closing time of a run-out lobby, and "Made it home"
  possible until hour 29 and not after.
- Verified: build and unit tests in CI. Not tried on a phone; a real check
  needs a lobby older than 24 hours.
- Human check on a device (needs a lobby made more than 24 and less than
  29 hours ago, with two accounts in it):
  - On the guest's phone, before the host opens the app: the hub lists the
    lobby as "Past lobby", not "ACTIVE". Open it: "Lobby closed", and
    "Made it home" can still be tapped; the other phone shows the message.
  - After hour 29: "Made it home" is off.
  - A lobby less than 24 hours old: everything as before.
- Next for B29: the migration file (second box in the backlog).
- Backlog: B29 stays open; its app part is ticked.
