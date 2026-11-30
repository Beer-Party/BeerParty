# 2026-11-30: S4 step 2, only the database writes a motion's result

- New file
  `supabase/migrations/20261130110000_motion_results_by_database_only.sql`.
  Nothing was run against the live project. Read only, the live list of
  policies and functions was looked at today: `motions_update_member` is
  still there, and none of the three files waiting in section 0 has been
  applied yet.
- Why: the policy `motions_update_member` lets every member of a lobby
  change every column of every motion in it. With a modified client a
  member could set "passed" on a motion that failed, or change where it
  goes. Since step 1 (#80) the app does not need that right any more,
  except for one column.
- What the file does:
  1. The trigger function `close_motion_when_all_members_voted` (it closes a
     motion when the last member votes) runs as its owner instead of as the
     voter. Its rule is unchanged. Without this, point 2 would stop it.
  2. Signed-in users may update only the column `notified_at` of `motions`;
     signed-out clients nothing.
  3. `motions_update_member` is replaced by `motions_mark_announced`: a
     member may set `notified_at` on a motion of their lobby that is closed,
     passed, due (one minute of slack for a phone clock that runs ahead) and
     not announced yet. It cannot be cleared again.
- A decision that differs from the backlog's wording, say so if you want it
  otherwise: the item asked for the app's `notified_at` write to move into a
  definer function. That needs a new app version that calls the function,
  and a third step afterwards. A column right plus a narrow rule gives the
  same protection with no app change, so the file can be applied as soon as
  the phones have the version with #80.
- A small gain: when two phones announce a motion in the same second, only
  the first write now changes a row, so "Motion time: Head towards ..." is
  posted once. (Today both writes succeed and it can be posted twice.)
- Also removed: `MotionResolveUpdateRequest` in `Lobby.swift`, unused since
  step 1.
- When to apply: once every phone in use has an app version from 2026-11-29
  or later. An older version writes the result itself; after this file that
  write is refused and such a phone no longer closes a motion whose voting
  time ran out (motions closed by the last vote work on every version).
- Verified: the file was run against a local, throwaway Postgres 16 built
  from `supabase/schema.sql` (not the live project; the live one is
  Postgres 17). It applies, and applies a second time. With three members
  and an outsider:
  - a member cannot set a result or change the destination (refused with an
    error);
  - `notified_at` cannot be set on a motion that is still open, that
    failed, or that is due in 30 minutes (no row changes);
  - the app's own write on a passed, due motion changes one row; the same
    write from a second member changes none; clearing it changes none;
  - a motion due in 30 seconds can be announced (the slack);
  - an outsider changes no row; a signed-out client is refused; the trigger
    function cannot be called directly;
  - `close_expired_motions` still closes a motion whose time ran out (one
    aye of three: not passed);
  - three ayes of three: the third vote closes the motion as passed,
    through the trigger;
  - a member can still propose a motion and read the list.
  The same checks against the snapshot without the file show the hole
  (every one of the `notified_at` writes changes a row, and so do the
  result writes). CI does not run SQL; it only checks that the app still
  builds without the removed type.
- Human must do:
  1. Merge, wait until both of you (and any testers) have the current app.
  2. Run the file in the Supabase SQL editor; tick its line in section 0.
  3. Two phones in one lobby: propose "in 5 min", vote aye on both: it
     closes at once as passed, and at its time both phones show "Motion
     time: Head towards ..." once. Propose another and vote on one phone
     only: after the voting time it shows as not passed on both.
- Backlog: step 2 ticked; S4 itself stays open until the file is applied.
