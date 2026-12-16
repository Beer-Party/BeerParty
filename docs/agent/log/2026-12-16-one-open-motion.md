# 2026-12-16: B40, database part: one open motion per lobby

- B40 has two parts. This is the migration file; the app part ("There
  is already an active motion." for the refused proposal, and reloading
  at once) needs `DatabaseError.isUniqueViolation`, which the open pull
  request #162 (B38) adds. A run after #162 is merged does it.
- New file `supabase/migrations/20261216100000_one_open_motion_per_lobby.sql`,
  in one transaction:
  1. In a lobby with more than one open motion, all but the newest are
     closed as not passed (the newest is the one every phone shows; the
     others could be voted on by nobody and would fail anyway). Votes
     are kept.
  2. A unique index `motions_one_active_per_lobby` on
     `motions (lobby_id) where status = 'active'`. A second open motion
     is refused with a unique violation (23505).
- "Open" is the column `status`, as in the app (`LobbyMotion.isActive`).
  A motion whose voting time is over stays `active` until some phone
  asks the database to close it; the app refuses a new motion in that
  time already ("There is already an active motion."), so the index
  refuses nothing the app lets through except the second of two
  proposals sent at nearly the same time.
- Until the app part ships, the second proposer reads "Couldn't create
  the motion." and sees the other motion at the next refresh (within 30
  seconds). Before this file they read "Motion opened for voting." and
  their motion was never shown to anyone.
- No app change, and `supabase/schema.sql` stays the snapshot of
  2026-11-26.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up users, lobbies and motions (not
  the live project):

  | Case | Result |
  |---|---|
  | lobby with three open motions | the newest stays open; two closed, `passed = false`, `resolved_at` set |
  | lobby with one open and one closed (passed) motion | both unchanged |
  | lobby with two open motions of the same `created_at` | one stays open (the higher id) |
  | votes on a motion that was closed by the file | kept |
  | file run a second time | no error, nothing changes |
  | member proposes while a motion is open | refused, code 23505 |
  | member proposes in a lobby without an open motion | taken |
  | last member votes, the trigger closes the motion, a member proposes again | taken |
  | voting time over, `close_expired_motions`, a member proposes again | taken |

- CI runs on the pull request, but nothing in it builds differently.
  The live database was not touched or read.
- What a human must do: run the file in the Supabase SQL editor; then
  on a phone create a motion, see "There is already an active motion."
  for a second one, let the first end (all vote, or wait ten minutes)
  and create another. Then tick the line in section 0.
- Backlog: a line for the file in section 0; B40's heading says what is
  done and what waits. B40 stays open for the app part.
