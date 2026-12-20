# 2026-12-20: three new backlog items

- Why: one piece of work could be started today (Q2 part 24, #183).
  Everything else that is unticked waits for an owner (S2, S6, S7, S9,
  S14 step 2, S17, S19, U6, U14, B27, the swipe case of B43), for a
  migration file to be applied (S4, S11 step 1b, B5 step 4, B29, Q8
  step 2, U19's app step), for one of those (Q12), or is in an open
  pull request (U20 #177, Q19 #178, U21 #179, Q18 #180, S18 #181, Q2
  part 23 #182). No `agent-queue` issue is open. The six open `agent`
  pull requests needed no repair: all green, no conflict, no comment.
- The database, read only (names of rules, functions, columns,
  indexes and constraints; no rows): none of the twelve files in
  section 0 has been applied. `join_lobby` and `create_lobby` exist
  only in their old one-argument forms, `lobby_closed_recently` does
  not exist, `drinks` has no `created_at`, no table is in the Realtime
  publication, `lobbies_invite_code_key`, `lm_insert_self` and
  `motions_update_member` are still there. The project is active, not
  paused.
- Read this time: `BACCalculator`, `BACBodyParameters`, `DrinkTime`,
  `DrinkHistory`, the widget's `AppIntent.swift`, `MakeLobbyView`,
  `LobbyCreation`, `LobbyInvite`, `RequirementsTour`,
  `ProfileInputLimits`, `NameLimits`, joining, leaving, adding a drink
  and the BAC write in `LobbyBackendService`, the places that write a
  BAC on the screen, and the CI workflow.
- Added, each with the lines that show it and a way to fix it:
  - **S20**: the invite code is a word of four or more characters that
    the host makes up, and codes can be tried without limit. After S11
    it is the only gate to a lobby. Three steps; the first (a code
    nobody can guess, filled in by "Make Lobby") needs no owner.
  - **Q20**: `LobbyBackendService.swift` is 1,450 lines; split by
    topic into extensions, one part per run, as begun with `+Events`.
  - **U22**: the BAC is written in per mille everywhere; users in
    countries that write it as a percentage read it ten times too
    high. Follow the phone's region as the weight already does.
- Where they stand: S20 at the end of section 1, Q20 at the end of
  section 3, U22 at the end of section 4. The open pull requests
  change `BACKLOG.md` at the first line of S18, Q18, Q19, U20 and U21
  and under Q2's part 22; this branch was merged with all six, and
  with #183, in a scratch copy without conflict.
- Three, not five: the rest of what was read gave nothing sure enough.
  Looked at and not added:
  - The Lock Screen buttons run without unlocking
    (`authenticationPolicy = .alwaysAllowed`), so whoever holds the
    locked phone can add a drink or vote. That is what the feature is
    for; B43 already asks the owners about these buttons.
  - Joining a lobby again with its code writes the role `guest` over
    the host's `admin` (`joinLobby` upserts the member row). Nothing
    in the app reads the role, and the `join_lobby` function of S11
    keeps it, so it goes away with S11 step 1b.
  - CI still prints the last 200 lines of the build only (noted on
    2026-12-13 and 2026-12-18); no failure so far was unreadable.
  - Eleven fonts have a fixed size; nine are on symbols and emoji, two
    on the titles of the login screen and the promises. Too little for
    an item.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All three were found by reading; none was reproduced on
  a phone.
- What a human must do: read the three items; delete, reorder or tag
  them as you see fit. For U22, say in an `agent-queue` issue if you
  want one unit for everybody or a switch instead of the region. The
  agent starts S20 step 1, Q20 and U22 on a later run once they are on
  `main`.
