# 2026-12-16: U19 step 1, the database knows when a drink was added

- U19: the 15 minutes for "Edit" and "Delete" count from the time a
  drink was drunk, because `drinks` has no column for when the row was
  added. A drink added for "15 minutes ago" or earlier can never be
  corrected. The fix has two steps; this is the migration file. The app
  step (read `created_at`, let `DrinkHistory.canModify` and the two
  requests use it, drop the warning line of `DrinkTime`) has to wait
  until an owner has applied the file: asking for a column that is not
  there fails the whole request.
- New file
  `supabase/migrations/20261216110000_drinks_created_at_for_edit_window.sql`:
  1. `drinks.created_at`, not null, default `now()`.
  2. A trigger that sets it to `now()` on every new row and keeps it on
     every update, whatever the client sends.
  3. The two rules of B27 (`drinks_update_own_recent`,
     `drinks_delete_own_recent`) written again with `created_at` in
     place of `consumed_at`; created here if B27's file was not applied.
- Two decisions that differ from the backlog's wording:
  - Rows that exist already get `created_at = consumed_at`, not the
    time of the migration. With the migration's time every old drink in
    an open lobby would have been open for editing for fifteen minutes
    (not in the app, but for a modified one).
  - The trigger was not in the backlog item. Without it a modified app
    could send its own `created_at` with a new drink, or move it
    forward with every edit, and keep a drink editable for the night.
- The rule for the row after an edit no longer asks for `consumed_at`
  within 15 minutes (it would refuse every edit of a backdated drink).
  The app never changes `consumed_at` in an edit. A modified app could
  move it on its own drink within the 15 minutes; the rule of S17
  (#158) limits it for new rows only. Left for a later item if the
  owners want it closed.
- Order: B27's file first, then this one. In the other order B27's
  file puts the old rules back; this file is then run once more. Both
  files and section 0 say so.
- The current app is not affected: it still asks for `consumed_at`
  within 15 minutes on top of the rules, and it never names the new
  column.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up users, lobbies and drinks (not the
  live project), once with this file alone and once after B27's file,
  the file run twice each time, then as a signed-in member:

  | Case | Result |
  |---|---|
  | rows from before the file | `created_at` equals `consumed_at` |
  | edit a drink from before, drunk 2 hours ago | no row changed |
  | edit a drink from before, drunk a minute ago | changed |
  | edit a "made it home" row | no row changed |
  | new drink dated 60 minutes ago, sent with a `created_at` of three days ago | taken, `created_at` is now |
  | edit that drink | changed |
  | set its `created_at` to tomorrow | value stays |
  | rename it to a system-event name; give it to another user | refused |
  | another member edits or deletes it | no row changed |
  | the same drink 16 minutes after adding: edit, delete | no row changed |
  | delete a drink added just now for "30 minutes ago" | deleted |
  | lobby closed: edit, delete a fresh drink | no row changed |

- CI runs on the pull request, but nothing in it builds differently.
  The live database was not touched or read.
- What a human must do: run B27's file if it is still waiting, then
  this file, in the Supabase SQL editor. On a phone: add a drink
  ("Now"), "Edit" and "Delete" work as before; a Lock Screen button
  still adds a drink. Then tick the line in section 0. Nothing new is
  visible until the app step.
- Backlog: a line for the file in section 0; U19's heading says what
  is done and what waits. U19 stays open.
