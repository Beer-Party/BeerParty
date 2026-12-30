# 2026-12-30: S20 step 2, invite codes cannot be tried without limit

- A migration file only:
  `supabase/migrations/20261230110000_limit_failed_join_attempts.sql`.
  No app code. Nothing was run against the live project.
- What it does: a table `join_attempts` (user, time; the typed code is
  not stored) and a new `join_lobby(code, nickname)`. A call with a
  code that no open lobby has is noted. With ten notes from the last
  hour every further call of that user is refused with the error P0004,
  a right code included, until the oldest note is an hour old. One
  user's calls are taken one after the other (advisory lock), so a
  burst of calls cannot slip past the count.
- A decision made here: a wrong code is now answered with **no row**
  and no error (it was the error P0002). An error undoes everything the
  call did, the note included, so counting and raising cannot go
  together. The app does not call `join_lobby` yet; S11 step 1b in the
  backlog now says what to expect.
- A second decision: a right code does not clear the notes. Otherwise
  joining a lobby of one's own between guesses would start the count
  again.
- The table cannot be read or written from the app: row level security
  without a rule, and no rights for `anon` and `authenticated`. Notes
  older than a day go at the same user's next wrong code; all go with
  the account.
- Not stopped by this: many accounts, ten tries an hour each. Said in
  the file.
- Verified, more than CI can: the file was run in a throwaway Postgres
  16 on the agent's machine (stub `auth.uid()`, `lobbies`,
  `lobby_members`, `member_state`; no real data), after
  `20261127120000`, twice in a row. Then: a right code in other
  capitals joins; ten wrong codes give ten empty answers; the next call
  with the right code fails with P0004; another user is not affected; a
  closed lobby's code counts as wrong; signed out gives 28000; with the
  notes made 61 minutes old the user joins again; notes two days old go
  at the next wrong code; deleting the user deletes the notes; a direct
  `select` on the table as `authenticated` is refused. Not tried: the
  advisory lock under real parallel calls, and the live project.
- `supabase/checks/which_migrations_are_applied.sql` has a line for the
  file. Tried in the same throwaway database in three states: "applied"
  after the file, "IN PART" after `20261127120000` was run again on top
  of it, "not applied" without it.
- Noticed and not changed: that check has no lines for the two files of
  2026-12-24 (`motion_times_by_database_only`,
  `position_time_by_database_only`).
- CI builds the app, which this pull request does not change.
- What a human must do: apply the file in the Supabase SQL editor after
  `20261127120000_join_and_create_lobby_functions.sql`, then tick its
  line in section 0. To try it there: nothing to see from the app yet.
