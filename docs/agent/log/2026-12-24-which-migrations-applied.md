# 2026-12-24: Q24, one query that says which migration files have been run

- Before: the files in `supabase/migrations/` are run by hand, so
  Supabase's own list knows nothing about them. The only record was
  the ticks in section 0 of the backlog; to know for sure, someone had
  to read the database's catalogue rule by rule (the agent did so on
  2026-12-18 and 2026-12-23).
- Now: `supabase/checks/which_migrations_are_applied.sql`. Paste it
  into the Supabase SQL editor and run it. One line per file: its
  name, "applied", "not applied" or "IN PART: run the file again",
  and what the answer rests on.
- It is a single SELECT and changes nothing. It reads the catalogue
  only (names of tables, columns, rules, functions and their text,
  triggers, indexes, the Realtime publication, rights); no row of any
  table of the app.
- "IN PART" covers the three cases an order of files cannot:
  `20261127120000` run before it was changed on 2026-12-15;
  `20261216110000` (U19) with `20261129110000` (B27) run after it,
  which puts the older drink rules back; and `20261204110000` (S12)
  after a later table gave signed-out clients rights again.
- What it cannot see, and says so in its first lines: whether the two
  pg_cron jobs are scheduled, and a function someone edited by hand.
- `20261215110000` is told by the constraint `lobbies_invite_code_key`
  being gone, not by the index the backlog item named: that index was
  in the database before the file.
- A folder of its own, `supabase/checks/`, so that `supabase db push`
  never takes it for a migration.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` (the state after the four files applied on
  2026-11-26):
  - on that database: those four "applied", the other twelve "not
    applied";
  - the twelve waiting files run one by one in the order of their
    names, the check run after each: exactly one more line turns to
    "applied" each time, 16 of 16 at the end;
  - each of the twelve run alone on a fresh copy: only its own line
    turns;
  - U19's file, then B27's: U19 "IN PART", B27 "applied";
  - the version of `20261127120000` from before 2026-12-15: "IN
    PART";
  - all sixteen applied, then a new table that `anon` may read:
    `20261204110000` "IN PART";
  - run inside a read-only transaction: no error.
- Also run once against the live project (a read of the catalogue, as
  on 2026-12-23; nothing was changed): the four files of 2026-11-26
  "applied", all twelve others "not applied". That is what yesterday's
  reading by hand found. The project is active, not paused.
- `README.md` ("Migrations") and the head of section 0 each have a
  line about the check.
- Not in the check yet: the two files written today
  (`20261224100000`, B45, and `20261224110000`, B46). Their pull
  requests are open next to this one and none can see the other. The
  run after they are merged adds the two lines: for B45, the text of
  `set_motion_timestamps` holds `least(`; for B46, the trigger
  `trg_set_member_state_position_time` on `member_state`.
- CI builds the app; nothing in it reads this file.
- What a human must do: nothing has to be done. To use it: paste the
  file into the SQL editor, run it, and tick in section 0 what it
  calls "applied".
- Backlog: Q24 ticked.
