# 2026-12-05: Q11, the old motions script is removed

- Backlog item Q11. `supabase_motions.sql` in the repo root was the first
  script for the motions tables and began with "Run this in Supabase SQL
  editor". It is out of date: it creates the rule `motions_update_member`
  (every member may change every column of a motion) and the trigger
  function without `security definer`. Once the migration of S4 step 2
  (`20261130110000_motion_results_by_database_only.sql`) is applied,
  running the old file again would quietly undo it.
- The file is deleted. Nothing is lost: checked that both tables, both
  types, the four indexes, the three functions with their triggers and all
  six rules it creates are in `supabase/schema.sql`, and the later changes
  are in `supabase/migrations/`.
- `README.md`: the line that named the file now says that the motions
  tables are in `supabase/schema.sql` and that the old script was removed.
- The mentions in older log files and in the text of backlog item S1 are
  history and stay as they are.
- No app code and nothing in the database changed, so no tests.
- Verified: build and unit tests in CI (nothing in the build uses the
  file).
- Human check: none on a device. If one of you still has a copy of the
  file on a laptop, do not run it against the project.
- Backlog: Q11 ticked.
