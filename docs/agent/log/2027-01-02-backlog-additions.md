# 2027-01-02: four new backlog items

- Why: nine `agent` pull requests were open and unmerged when this
  run started (#206 to #214), all green, none with a conflict or a
  review comment, so nothing needed repair. `main` has not moved since
  the merges of the 2026-12-26 branches, and no `agent-queue` issue was
  open. No piece of code work could be started beside them, for the
  reasons of 2026-12-31 and 2027-01-01, checked again today against
  the open pull requests' diffs: everything unticked waits for an
  owner (S2, S6, S7, S9, S14 step 2, S17, S19, U6, U14, B27, B43, B45,
  B46), for a migration file to be applied (S4, S11 step 1b, B5 step
  4, B29, Q8 step 2, U19's app step), for one of those (Q12, S20 step
  3), is covered by an open pull request (B47 by #206, U27 by #207,
  S20 step 2 by #210), or would change lines an open pull request
  changes (the last part of Q2 against #209; Q20 part 4: the drink
  requests end where #212's removed lines begin and the drink reads
  lie between the two blocks #208 removes; U26 against #206). B48,
  B49, Q25 to Q27 and U28 to U34 exist only in #211, #213 and #214,
  not on `main`, so they were not started either.
- The database was not read in this run.
- Read this time: `PreLobbyView`, `LobbyLoginView`, `MakeLobbyView`,
  `LobbyListItem`, `LobbyActions`, `LobbyActionsSection`, the start of
  `ProfileSetupView`, `AppIntent.swift`, `LockScreenQuickAdd.swift`,
  `LobbyLiveActivityService`, `QuickAddActivityPlan`,
  `BeerPartyWidgetLiveActivity`, `QuickAddBar`, `MotionReminderService`,
  `AuthViewModel`, `BeerPartyApp`, `RootView`, `Supabase.swift`,
  `leaveLobby` and `deleteLobby`, `ci.yml`, both `Info.plist` files,
  the entitlements and the build settings.
- Added, each with the lines that show it and a way to fix it:
  - **B50**: opening the app without a connection, more than an hour
    after the last use, most likely shows the login screen although
    the user is signed in, and ends the Lock Screen buttons.
  - **U35**: the hub's "Edit Profile" button has no name for
    VoiceOver, and the same photo is drawn twice.
  - **U36**: a past lobby leaves "Your Lobbies" only by deleting
    drinks (guest) or the whole lobby for everyone (host); a "Hide"
    kept on the phone.
  - **U37**: the custom Lock Screen button says "Custom", not the
    drink's name.
- Where they stand: B50 in front of B39, which it continues; U35 to
  U37 in front of U19. Each is more than forty lines from every line
  the nine open pull requests change in `BACKLOG.md`. This branch was
  merged with all nine in a scratch copy without conflict. Owners:
  move them as you like.
- Four, not five: nothing else read was sure enough. Looked at and
  not added: CI builds the whole app for pull requests that change
  only files under `docs/` (six to fourteen minutes each; free for a
  public repository, and a check that does not run cannot be
  required); the Lock Screen presets are fixed amounts (330 ml, 150
  ml, 44 ml), which U30 touches.
- B50 rests on how supabase-swift 2.41.1 behaves, written from
  memory: the library's source could not be fetched in this run. The
  item says so and asks whoever takes it to check first.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All four were found by reading; none was reproduced on
  a phone.
- What a human must do: read the four items; delete, reorder or tag
  them as you see fit. U36 asks one question. More useful than any of
  them: merging #206 to #214 and running the files of section 0,
  which is what nearly all of the remaining backlog waits for.
