# 2027-01-01: four new backlog items

- Why: eight `agent` pull requests were open and unmerged when this
  run started (#206 to #213), all green, none with a conflict or a
  review comment, so nothing needed repair. `main` has not moved since
  2026-12-26, and no `agent-queue` issue was open. No piece of code
  work could be started beside them, for the reasons of 2026-12-31,
  looked at again today: everything unticked waits for an owner (S2,
  S6, S7, S9, S14 step 2, S17, S19, U6, U14, B27, B43, B45, B46), for
  a migration file to be applied (S4, S11 step 1b, B5 step 4, B29, Q8
  step 2, U19's app step), for one of those (Q12, S20 step 3), is
  covered by an open pull request (B47 by #206, U27 by #207, S20 step
  2 by #210), or would change lines an open pull request changes (the
  last part of Q2 against #209, Q20 part 4 and `closeLobby` against
  #208, U26 against #206). B48, Q25, U28 and U29 to U33 exist only in
  #211 and #213, not on `main`, so they were not started either.
- The database was read once (names of functions, rules, columns,
  indexes and triggers only, no row of any table): none of the
  fourteen files of section 0 has been applied. The project is up,
  not paused.
- Read this time: `DrinkDraft`, `DrinkCorrection`, `DrinkAmounts`,
  `DrinkHistory`, `DrinkTime`, the drink form, sheet and history
  sections, `LobbyActions`, `TwoTapConfirmation`,
  `LobbyViewBackendCoordinator`, `Lobby.swift`, `BACGraphWindow`,
  `BACGraphSection`, `BACTimeframe`, `BACUpload`, `BACSnapshotCache`,
  `LobbyExpiry`, `MadeItHomeWindow`, `DecimalInput`, `UserFacingError`,
  `DatabaseError`, `RootView`, `Supabase.swift`, both `Info.plist`
  files, the build settings and the shared scheme in the project,
  the widget target's files, the UI test target, `ci.yml` and
  `README.md`.
- Added, each with the lines that show it and a way to fix it:
  - **B49**: "Edit Drink" fills the ABV field with one decimal, so
    saving a drink of 4.75 % without touching the field makes it
    4.8 %. Small.
  - **Q26**: no migration file is ever run by CI; a job with a
    Postgres container that loads `schema.sql`, runs every waiting
    file twice and then the "which are applied" query.
  - **Q27**: the UI test target (Xcode's template, in no scheme) and
    two empty widget files.
  - **U34** (`needs-owner`): every target is built for iPad too, and
    no screen was ever looked at there; iPhone only, or try it.
- Where they stand: B49 in front of B43, Q26 and Q27 in front of Q20,
  U34 in front of U14; each more than twenty lines from every line
  the eight open pull requests change in `BACKLOG.md`. This branch was
  merged with all eight in a scratch copy without conflict. Owners:
  move them as you like.
- Four, not five: nothing else read was sure enough. Looked at and
  not added: the number fields read only the digits 0 to 9, so a
  keyboard that types Arabic or Persian digits cannot enter a volume
  (the app is in English only; not tried); `Supabase.swift` accepts an
  `http://` address for the server (only the owners set it).
- One thing for Q25 (in #211), found while reading the database: the
  trigger `trg_set_motion_timestamps` was there before
  `20261224100000_motion_times_by_database_only.sql`; only the text of
  the function `set_motion_timestamps` tells whether that file was
  run. The line Q25 adds to the check query has to look at the
  function, not at the trigger.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All four were found by reading; none was reproduced on
  a phone. For B49, that `%.1f` turns 4.75 into "4.8" and 0.05 into
  "0.1" was tried in this session (Python's `'%.1f' %`, the same C
  rule).
- What a human must do: read the four items; delete, reorder or tag
  them as you see fit. U34 needs a decision. More useful than any of
  them: merging #206 to #213 and running the files of section 0, which
  is what nearly all of the remaining backlog waits for.
