# 2026-12-15: S17, the database asks a new drink for an open lobby and a believable time

- Backlog item S17. The one rule for new rows in `drinks` asked only for
  membership and the user's own id. That the lobby is open and that the
  time makes sense was checked on the phone alone, so an older or
  modified app could add a drink to last month's lobby or one dated next
  week, into everybody's graph.
- New file
  `supabase/migrations/20261215100000_drinks_insert_open_lobby_and_time.sql`.
  It replaces the rule "user inserts own drinks" by
  `drinks_insert_own_open_lobby`, which asks for the same two things and,
  for a row with more than 0 ml, also for an open lobby and for a
  `consumed_at` between "the lobby was made" and "now".
- Decisions made, say so if they should differ:
  - Ten minutes of room on both sides of the time. `consumed_at` comes
    from the phone's clock, the two limits from the server's. The item
    said "a few minutes"; ten was taken because a refused drink is worse
    than a drink that is ten minutes off. A phone whose clock is more
    than ten minutes ahead gets "Couldn't add the drink" for every drink
    until its clock is right (phones set their clock by themselves unless
    that is switched off).
  - Rows with 0 ml, or without a volume, pass as before. "Made it home",
    "lobby closed" and "motion due" are still written that way (B5), two
    of them after closing, and such a row adds nothing to a BAC. The
    exception can go with B5 step 4.
  - The 24 hours are not in the rule. A lobby that has run out counts as
    open in the database until the job of B29 closes it; the rule
    follows `is_active`, as the rule for motions does.
- No app change, and `supabase/schema.sql` is left as the snapshot of
  2026-11-26.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up users and lobbies (not the live
  project), as a signed-in user, before and after the file:

  | Insert | Before | After |
  |---|---|---|
  | member, open lobby, now | taken | taken |
  | member, open lobby, 60 minutes ago | taken | taken |
  | member, open lobby, no time sent (Lock Screen button sends one, but the column has a default) | taken | taken |
  | member, open lobby, 5 minutes in the future | taken | taken |
  | member, open lobby, dated next week | taken | refused |
  | member, open lobby, dated before the lobby was made | taken | refused |
  | member, closed lobby, real drink | taken | refused |
  | member, closed lobby, "made it home" row | taken | taken |
  | member, open lobby, "motion due" row | taken | taken |
  | host, closed lobby, "lobby closed" row | taken | taken |
  | member, with another user's id | refused | refused |
  | not a member, real drink or 0 ml row | refused | refused |

  The file was run twice in a row without an error.
- CI runs on the pull request, but nothing in it builds differently.
  The live database was not touched or read.
- What a human must do: run the file in the Supabase SQL editor, then
  on a phone add a drink ("Now" and "30 min ago") in an open lobby and
  tap a Lock Screen button once; all three must still work. Then tick
  the line in section 0 and S17.
- Backlog: S17 is marked `needs-owner` with the file named; a line for
  the file is in section 0.
