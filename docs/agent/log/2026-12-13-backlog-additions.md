# 2026-12-13: three new backlog items

- Why: the backlog on `main` has nothing the agent can start except
  Q2 (today's other pull request). What is unticked waits for an owner
  (S2, S6, S7, S9, S14 step 2, U6, U14, B27), for a migration file to
  be applied (S4, S11 step 1b, B5 step 4, B29, Q8 step 2), for one of
  those (Q12), or is in an open pull request (B35, B36, B37, Q14, U18).
  Yesterday's five items (B38 to B41, Q15) are in the open pull request
  #153 and not on `main` yet; they were not started today, because the
  owners have not seen them. The two `agent-queue` issues (#128, #147)
  have no step left that is not in an open pull request.
- How: the profile save, `ProfileImageService`, `ProfilePhotoPath`,
  `LocationTrackingService`, `AuthViewModel`, `BACCalculator`, the
  leave and location functions of `LobbyView` and
  `LobbyBackendService`, the drink functions and the CI workflow were
  read, next to `supabase/schema.sql` and the migration of B27.
- Added, each with the lines that show it and a way to fix it:
  - **S15**: a profile photo whose save failed stays in the public
    bucket for good, one more file per further try.
  - **S16**: a position can be written into a lobby in the seconds in
    which its member leaves it; small, but one line of order fixes it.
  - **U19**: a drink logged for 15 minutes ago or earlier can never be
    corrected. The fix U13 named (a `created_at` column) waited for S1,
    which is done.
- Three, not five: nothing else read today was certain enough to
  write down.
- Where they stand: S15 and S16 at the end of section 1, U19 at the
  end of section 4. These places were chosen so that this pull request
  does not conflict with #153 (which adds after B37 and after Q14) or
  with the ticks of #141 to #145; any order of merging works.
- Not added, though noticed: CI prints only the last 200 lines of the
  build (`tail -n 200` in `ci.yml`); so far every failure could be read
  from them. `AuthViewModel.loadInitialSession` treats a session that
  cannot be renewed without a connection as "signed out" for a moment
  at start; that belongs to B39 (in #153).
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All three were found by reading; none was reproduced on
  a phone. S15 needs the profile write alone to fail after the upload
  worked, which is hard to make happen by hand; the order of the two
  requests in `saveProfile` shows it.
- What a human must do: reorder or delete items as you see fit. To
  see U19: add a drink with "When: 30 minutes ago" and look for "Edit"
  in the drink history.
