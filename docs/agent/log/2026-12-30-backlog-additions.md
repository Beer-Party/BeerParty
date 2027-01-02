# 2026-12-30: three new backlog items

- Why: no `agent` pull request and no `agent-queue` issue was open
  when this run started (#191 to #204 are merged). Five pieces of work
  could be started: B47 (#206), U27 (#207), Q20 part 3 (#208), Q2 part
  29 (#209) and S20 step 2 (#210). Everything else that is unticked
  waits for an owner (S2, S6, S7, S9, S14 step 2, S17, S19, U6, U14,
  B27, B43, B45, B46), for a migration file to be applied (S4, S11
  step 1b, B5 step 4, B29, Q8 step 2, U19's app step) or for one of
  those (Q12, S20 step 3). U26 was not taken: it changes the lines of
  `QuickAddDrinkIntent.perform` that #206 changes, and it still waits
  for one tap on a locked phone. This is the sixth pull request.
- Read this time: `PreLobbyView`, `LobbyLoginView`,
  `MotionReminderService`, `AuthViewModel.signOut`, `LastNickname`,
  `LobbyLiveActivityService` (the custom button), the widget's
  `AppIntent.swift`, `LockScreenQuickAdd.swift`,
  `LobbyBackendService.swift`, the drink code of `LobbyView`, the
  migration files of S11 and B38 and
  `supabase/checks/which_migrations_are_applied.sql`.
- Added, each with the lines that show it and a way to fix it:
  - **B48**: a custom Lock Screen button is saved per lobby and never
    removed, not at sign-out either. Small.
  - **Q25**: the "which migrations are applied" query has no lines for
    the two files of 2026-12-24, and the paragraph at the top of
    section 0 still says "twelve".
  - **U28**: the hub's line "Joined lobby ..." / "Lobby ... created."
    is never cleared.
- Where they stand: B48 in front of B44, Q25 in front of Q24, U28 in
  front of U20; each at least ten lines from every line the other five
  pull requests of today change in `BACKLOG.md`. This branch was merged
  with all five in a scratch copy without conflict. Owners: move them
  as you like.
- Three, not five: nothing else read was sure enough. Looked at and
  not added: a "Motion time" notification planned on a locked phone
  still fires after the host has deleted the lobby (rare, and the
  notification names a place the member agreed to); two taps on a Lock
  Screen button within a few milliseconds (said in #206).
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All three were found by reading; none was reproduced on
  a phone.
- What a human must do: read the three items; delete, reorder or tag
  them as you see fit.
