# 2026-12-24: B45 step 1, the database sets the times of a motion

- Before: the app sends `target_at` and `voting_closes_at` with a new
  motion, worked out from the phone's clock. The trigger function
  `set_motion_timestamps` filled them in only when they were missing.
  A fast clock lengthens voting and sends the lobby off late, a clock
  ten minutes slow cannot propose at all, and a modified app can send
  a voting time that ends next year.
- Now, as a file for an owner to run:
  `supabase/migrations/20261224100000_motion_times_by_database_only.sql`.
  It replaces that one function: `created_at := now()`, `target_at :=
  created_at + delay_minutes`, `voting_closes_at :=` the earlier of
  `created_at + 10 minutes` and `target_at` (the rule of B17, as in
  `MotionTally.votingClosesAt`), whatever was sent. The trigger is
  made again with the same name, so the file stands on its own.
- No app change. The current app sends the same values, to within the
  second the request takes, and reads the stored row back.
- Not applied: the live project was not touched.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with a made-up user and lobby (not the live
  project):

  | New motion sent with | Before | After |
  |---|---|---|
  | delay 15, clock 10 minutes fast | due in 25, voting 20 minutes | due in 15, voting 10 |
  | delay 15, clock 10 minutes slow | refused (`motions_vote_close_after_create`) | due in 15, voting 10 |
  | delay 5, voting until next year | voting for a year | due in 5, voting 5 |
  | delay 45, right times | due in 45, voting 10 | the same |
  | delay 10, no times | due in 10, voting 10 | the same |
  | delay 10, `created_at` of yesterday | | `created_at` is now |
  | no delay, or delay 7 | refused | refused |

  Closing a motion (an update) leaves its times alone. Running the
  file twice gives no error and one trigger.
- CI builds the app; nothing in it reads this file.
- What a human must do:
  - Run the file in the Supabase SQL editor and tick its line in
    section 0 of the backlog. It can be run before or after the other
    waiting files.
  - Afterwards, on a phone: propose a motion with a delay of 5
    minutes: voting closes after 5 minutes, "Motion time" comes after
    5. Propose one with 30: voting closes after 10.
- Backlog: B45 stays open and is tagged `needs-owner` until the file
  is applied; a line for the file is in section 0. Step 2 (the app no
  longer sends the two times) must not ship before the file is run.
- The check file of Q24 (pull request of the same day) does not know
  this file yet, because neither is on `main`; the run after both are
  merged adds its line.
