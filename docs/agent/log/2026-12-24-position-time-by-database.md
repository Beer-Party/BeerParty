# 2026-12-24: B46, the database dates a shared position

- Before: the app sends its own clock's time as `updated_at` with
  every position, and the database stored it. Other phones hide a pin
  older than five minutes by that time, and the hourly clean-up (S5)
  empties positions by it. A phone six minutes slow is on nobody's
  map; a row dated ahead is never cleaned up.
- Now, as a file for an owner to run:
  `supabase/migrations/20261224110000_position_time_by_database_only.sql`.
  One trigger on `member_state`, before insert and update, sets
  `updated_at := now()` on a new row, when `lat` or `lng` changes
  (also to empty), and when the write sends a time other than the
  stored one. Otherwise the stored time stays.
- One thing is different from the backlog's wording, on purpose. The
  item said "when `lat` or `lng` is written with a new value". A
  member who stands still sends the same position again every two
  minutes (`LocationResend`), so that the pin does not vanish after
  five; under that wording these writes would no longer renew the
  age, and everyone sitting in a bar would drop off the map. A
  trigger cannot see which columns a request named, but it can see
  that the position write sends a time and the BAC write
  (`UpsertMemberBACRequest`) sends none. So "a time other than the
  stored one was sent" counts as a write of the position, and the
  time itself is thrown away. A client can renew the age only to
  "now", and only by writing.
- No app change. Not applied: the live project was not touched.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with a made-up user and lobby, the requests
  written the way the app's upserts reach the database:

  | Write | Before | After |
  |---|---|---|
  | new position, phone 6 minutes slow | 6 minutes old at once | age 0 |
  | same position again, phone 2 days ahead | dated 2 days ahead, never cleaned up | age 0 |
  | BAC write on a row 3 minutes old (upsert and update) | | still 3 minutes old |
  | position cleared with a time of yesterday | | empty, age 0 |
  | clean-up on a row 2 hours old | | emptied (the row's time is then now) |
  | clean-up on a fresh row | | left alone |
  | as a signed-in member through the rules, time a year ahead | | age 0 |
  | new row with a time a year ahead | | age 0 |

  Running the file twice gives no error and one trigger.
- Two side effects, written in the file's header: rows the clean-up
  empties get a new `updated_at` (nothing reads the age of an empty
  position), and joining a lobby again renews the age of a position
  still stored, as before.
- CI builds the app; nothing in it reads this file.
- What a human must do:
  - Run the file in the Supabase SQL editor and tick its line in
    section 0. It can be run before or after the other waiting files.
  - Afterwards, with two phones in a lobby, both sharing: stay put for
    ten minutes; both pins stay on both maps. Then set one phone's
    clock ten minutes back by hand: its pin is still on the other
    phone's map (before the file it would be gone).
- Backlog: B46 stays open and is tagged `needs-owner` until the file
  is applied; a line for the file is in section 0.
- The check file of Q24 (pull request of the same day) does not know
  this file yet; the run after both are merged adds its line.
