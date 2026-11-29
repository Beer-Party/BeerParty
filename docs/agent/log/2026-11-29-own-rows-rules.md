# 2026-11-29: B27, the rules that make "Leave Lobby" and "Edit Drink" work

- New file
  `supabase/migrations/20261129110000_leave_lobby_and_own_drink_rules.sql`.
  Nothing was run against the live project. Read only, the live policy list
  was looked at again today: it is still as in `supabase/schema.sql` (no
  DELETE rule on `drinks`, `lobby_members`, `member_state`,
  `lobby_member_bac_params`; no UPDATE rule on `drinks`).
- What that means today, most likely (nobody has tried it on a phone yet):
  "Leave Lobby" closes the screen but the user is still a member and the
  lobby comes back in "Your Lobbies"; "Edit Drink" and deleting a drink say
  the 15 minutes are over, whenever they are tried.
- What the file adds:
  1. `drinks`, update and delete: a user's own drink, in an open lobby, for
     15 minutes after the drink's time, not the system-event rows (names
     starting with `__`). These are the app's own rules
     (`DrinkHistory.canModify`). An edit cannot hand the drink to someone
     else, move it out of the 15 minutes or turn it into a system-event
     row.
  2. `lobby_members`, delete: a user's own membership, except the lobby's
     creator (the app offers the creator "Delete Lobby" instead).
  3. A trigger on `lobby_members`: when a membership row goes, that
     member's drinks, position, BAC values and votes on motions still open
     go with it, in the same step.
- A decision that differs from the backlog's wording, say so if you want it
  otherwise: the item asked for delete rules on all four tables. The file
  gives `member_state` and `lobby_member_bac_params` no delete rule and
  uses the trigger instead. The app sends four separate deletes when
  leaving; with a rule on each, a connection that drops in between leaves a
  member who is still in the lobby but without drinks or BAC values. With
  the trigger, leaving is all or nothing, and no app change is needed (the
  app's first three deletes then remove at most the last 15 minutes of
  drinks, the fourth does the work).
- Also runs when a whole lobby or an account is deleted; the same rows are
  going anyway. "Delete Lobby" was tried with the trigger in place.
- Verified: the file was run against a local, throwaway Postgres 16 built
  from `supabase/schema.sql` (not the live project). It applies, and
  applies a second time. With three users and three lobbies:
  - own drink of 2 minutes ago: edited and deleted; own drink of 20 minutes
    ago, someone else's drink, a "made it home" row, a drink in a closed
    lobby: untouched;
  - renaming a drink to `__home__:...`, moving it an hour back, handing it
    to another user: refused with an error;
  - leaving the way the app does: membership, all drinks, position, BAC
    values and the vote on the open motion gone; the vote on a decided
    motion, the other members' rows and the same user's rows in another
    lobby untouched;
  - the creator cannot leave; a member cannot remove another member or
    delete their own position or BAC row; a signed-out client can delete
    nothing; the trigger function cannot be called directly;
  - "Delete Lobby" by the creator and deleting an account still remove
    everything.
  CI does not run SQL.
- Backlog: B27 is not ticked. Its checkbox line sits directly under lines
  that the open pull request for B26 (#83) changes, and ticking it would
  make the two pull requests collide. More to the point, the item is not
  done until the file is applied and tried. The item now says so and is
  marked `needs-owner`; the file is listed in section 0.
- Human must do:
  1. Before applying, on a phone: "Leave Lobby" in a test lobby, then look
     at "Your Lobbies" (the lobby is expected to come back); edit a drink
     added a minute ago (expected: the "15 minutes" message).
  2. Merge, then run the file in the Supabase SQL editor.
  3. Try again: leaving really removes you (the other phone's member list
     and graph lose you within about two minutes); editing and deleting a
     drink of the last 15 minutes works, an older one still does not.
  4. Tick the line in section 0 and the item B27.
