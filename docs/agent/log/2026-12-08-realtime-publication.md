# 2026-12-08: Q8 step 1, the database tells Realtime about drinks, events and motions

- Backlog item Q8 ("replace polling with Supabase Realtime", after S1,
  which is done). It had no steps; this run split it in three (in
  `BACKLOG.md`) and did the first.
- Why a database file comes first: Realtime only reports changes of
  tables that are in the publication `supabase_realtime`. Read from the
  live project's catalogs today (no rows): the publication exists and is
  empty. Without this file the app could subscribe and would hear nothing.
- New file
  `supabase/migrations/20261208110000_realtime_for_drinks_events_motions.sql`:
  adds `drinks`, `lobby_events` and `motions` to that publication, each
  only if it is not in it yet.
- Decision made, say so if it should differ: locations (`member_state`),
  the member list (`lobby_members`, `lobby_member_bac_params`) and the
  votes (`motion_votes`) are **not** added, although Q8 names locations.
  For a new or changed row Realtime applies the table's read rules to
  every listener, so a phone only hears about its own lobbies. For a
  deleted row it cannot (the row is gone), and it sends the row's primary
  key to every signed-in listener of the table. For the three tables in
  this file the key is the row's own random id, which tells a stranger
  nothing. For the other four the key contains the user's id together
  with the lobby's or the motion's id: every listener would learn "this
  user was in this lobby" whenever someone leaves. They stay on the
  timers. If locations are wanted live later, the table would need a key
  of its own first.
- The three tables keep their default replica identity (checked on the
  live project: default for all), so an update or delete never carries
  the old row's contents.
- No app change, so nothing changes for users. The Supabase Swift package
  the app already uses contains the Realtime client; step 2 needs no new
  dependency.
- Verified on a local, throwaway Postgres 16 with empty stand-in tables
  (not the live project):

  | Start | After the file |
  |---|---|
  | no publication at all | publication made, the three tables in it |
  | run a second time | unchanged, no error |
  | publication with `motions` and one other table in it already | the two missing ones added, the other table left alone |
  | the "to undo" line from the file | the three tables are out again |

  What it cannot show: that the hosted Realtime service then delivers
  changes, and to whom. That is step 2's device check. CI only confirms
  that the app still builds; it does not run SQL.
- State of the live project today (catalogs only): active, not paused.
  None of the seven files waiting in section 0 has been applied yet (the
  new functions, rules and limits they would create are not there).
- Human must do:
  - Run the file in the Supabase SQL editor. It does not depend on the
    other waiting files.
  - Optional check: Database, Publications in the dashboard shows
    `supabase_realtime` with three tables.
- Backlog: Q8 gets three steps, step 1 ticked; one line added to
  section 0.
