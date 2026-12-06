# 2026-12-06: B5 step 3c, the database refuses every row in `lobby_events`

- Not a backlog item until today. Found while testing the migration for
  B29 on a local database: a "Made it home" sent to `lobby_events` came
  back with `infinite recursion detected in policy for relation
  "lobby_events"`.
- The cause: `20261125110000_allow_made_it_home_after_closing.sql` (U12,
  applied 2026-11-26) lets a member send "made it home" when "the lobby
  has a `lobby_closed` event from the last 5 hours". That is a query on
  `lobby_events` inside the insert rule of `lobby_events`. Postgres
  refuses such a statement while planning it, whatever the row is. So
  since that file was applied, no signed-in user can add any event: not
  "made it home", not "lobby closed", not "motion due", also in an open
  lobby.
- Why nobody saw it: the app (B5 step 3a) still writes the older
  `__home__:` / `__closed__:` / `__motion_due__:` rows in `drinks` and
  treats the new write as best effort; it reads both (step 3b). Everything
  on screen has come from the old rows.
- Checked against the live project, reading only the catalogs (no rows):
  the insert rule there is the one from that file, and the table's
  statistics show no row was ever inserted.
- The fix, `supabase/migrations/20261206100000_fix_lobby_events_insert_rule.sql`:
  - new function `lobby_closed_recently(lobby, window = 5 hours)`: "does
    this lobby have a closing note from the last 5 hours?". It runs with
    the owner's rights, so the rule no longer reads its own table. It
    answers only for a lobby the caller is a member of; signed-out
    clients may not call it.
  - the insert rule again, word for word as before except that it calls
    the function.
- No app change.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up rows (the live project is Postgres
  17; this check works the same in both):

  | As a signed-in member | Before | After |
  |---|---|---|
  | "made it home", open lobby | refused (recursion) | accepted |
  | "made it home", lobby closed with a note minutes ago | refused (recursion) | accepted |
  | "made it home", closed lobby without a note | refused (recursion) | refused by the rule |
  | "made it home", note 23 hours old | refused (recursion) | refused by the rule |
  | "lobby closed" by a guest | refused (recursion) | refused by the rule |
  | "lobby closed" by the host, then a second time | refused (recursion) | accepted, then refused (once per lobby) |
  | an event in another member's name | refused (recursion) | refused by the rule |
  | signed out: call the new function | - | permission denied |

  The file applies twice without error. CI only confirms that the app
  still builds; it does not run SQL.
- Human must do:
  - Run the file in the Supabase SQL editor (section 0 of the backlog,
    first line). It does not depend on the other waiting files.
  - Afterwards, two phones in one lobby: "Made it home" on one shows on
    the other once (not twice); "Closing Time" shows "lobby closed" once;
    a passed motion is announced once. From then on the app reads these
    from both tables for the first time, so doubles are the thing to look
    for. In the Supabase table editor, `lobby_events` should now have
    rows.
- Backlog: B5 gets a ticked "Step 3c"; one line added to section 0. B5
  step 4 must wait for this file to be applied.
