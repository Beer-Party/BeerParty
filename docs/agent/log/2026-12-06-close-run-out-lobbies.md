# 2026-12-06: B29 (database part), the database closes lobbies older than 24 hours

- Backlog item B29, the second of its two parts. The app part is #111
  (open): every phone treats a lobby older than 24 hours as closed. The
  database still called such a lobby open until the host's phone happened
  to open it, and nobody wrote its closing note.
- New file `supabase/migrations/20261206110000_close_run_out_lobbies.sql`
  with one function, `close_run_out_lobbies()`, meant to run every 15
  minutes (pg_cron is already installed on the project). Each run:
  1. sets `is_active = false` on every open lobby older than 24 hours;
  2. writes the `lobby_closed` event, in the host's name, for every closed
     lobby that ran out less than 5 hours ago and has no closing note.
     That also covers a lobby the host's phone marked closed just before.
- Decisions made, say so if they should differ:
  - A lobby that ran out more than 5 hours ago is closed without a note.
    An event always carries the time it is written, so a late note would
    start the 5 hours of "Made it home" and live updates again in a lobby
    from last week (this matters on the first run, which finds all the
    old ones). The app of #111 then takes "made + 24 hours" as the
    closing time.
  - A lobby closed with "Closing Time" is never given a second note; the
    older `__closed__:` row in `drinks` counts as a note too.
  - With a job every 15 minutes the note is up to 15 minutes later than
    the exact 24 hours. The app uses the note's time when there is one.
  - The app cannot call the function (no rights for signed-in or
    signed-out clients).
- No app change. `supabase/schema.sql` is left as the snapshot of
  2026-11-26.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up lobbies (not the live project):

  | Lobby | After one run |
  |---|---|
  | open, 2 hours old | still open, no note |
  | open, 25 hours old | closed, note in the host's name |
  | open, 4 days old | closed, no note |
  | already marked closed, 26 hours old, no note | note written |
  | closed by "Closing Time" (old-style row only), 26 hours old | no second note |
  | closed by "Closing Time" (event), 26 hours old | no second note |
  | closed by hand, 3 hours old, no note | untouched |

  A second run changes nothing. A signed-in and a signed-out client both
  get "permission denied". The file applies twice without error. CI only
  confirms that the app still builds; it does not run SQL.
- Found on the way, and important for this item: today the database
  refuses every row that the app sends to `lobby_events`. That is fixed
  by another file from today,
  `20261206100000_fix_lobby_events_insert_rule.sql` (its own pull
  request). This function is not affected (it does not go through the
  row rules), but "Made it home" after such a closing is only accepted
  into `lobby_events` once that fix is applied too; tested locally with
  both files. The older way of saving it keeps working either way.
- State of the live project today (catalogs only): none of the files
  waiting in section 0 has been applied; pg_cron is installed.
- Human must do:
  - Run the file in the Supabase SQL editor, then the three
    `cron.schedule` lines at its end (remove the `--`). On the first run
    every lobby older than 24 hours that is still "open" is closed.
  - Check a day later: a lobby made yesterday shows as "Past lobby" on
    every phone, and its invite code can be used for a new lobby.
- Backlog: one line added to section 0. The "Database" box of B29 only
  exists in #111, which is still open; the next run ticks it once both
  are merged.
