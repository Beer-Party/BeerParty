# 2026-12-22: three new backlog items

- Why: one piece of work could be started today (Q2 part 26, #187).
  Everything else that is unticked on `main` waits for an owner (S2,
  S6, S7, S9, S14 step 2, S17, S19, U6, U14, B27, the swipe case of
  B43), for a migration file to be applied (S4, S11 step 1b, B5 step
  4, B29, Q8 step 2, U19's app step), for one of those (Q12), or is in
  an open pull request (U20 #177, Q19 #178, U21 #179, Q18 #180, S18
  #181, Q2 parts 23 to 25 #182 #183 #185). S20, Q20 and U22 exist only
  in #184, B45, B46, Q21, Q22 and U23 only in #186; they are not
  started before they are on `main`. No `agent-queue` issue is open.
  The ten open `agent` pull requests needed no repair: all green, no
  conflict, no comment. Nothing has been merged since 2026-12-18.
- Read this time: `BeerPartyWidgetLiveActivity`, `LobbyLoginView`,
  `LobbyViewBackendCoordinator`, `BACGraphSection`, `AddDrinkSection`,
  `BACSeriesLabels`, the chart palette in `AppVisualTheme`, the map
  functions and the timers of `LobbyView`, the two files of the UI
  test target, the scheme, the README and the CI workflow.
- Added, each with the lines that show it and a way to fix it:
  - **Q23**: eleven availability checks for iOS 16.2 and 17 in an app
    that is built for iOS 26.2, two of them with an `else` branch that
    can never run.
  - **U24**: the graph has eight colours and starts again at the
    first with the ninth member. Dashes for the second round.
  - **U25**: the beer and the water drop in the compact Dynamic
    Island are written as buttons; as far as Apple's documentation
    says, a tap there opens the app and adds nothing. Worded "most
    likely": it needs one try on a phone with a Dynamic Island.
- Where they stand: Q23 in front of Q15, U24 and U25 in front of U14.
  Not at the ends of the sections, where they would belong by age:
  #184 and #186 add their items at the ends of sections 1 to 4, in
  front of Q17 and in front of U19, and lines added at the same place
  would conflict. Owners: move them as you like. This branch was
  merged with all eleven open branches (#187 included) in a scratch
  copy without conflict.
- Three, not five: the rest of what was read gave nothing sure enough.
  Looked at and not added:
  - The UI test target holds Xcode's two template files (a launch, a
    launch-time measurement, a launch screenshot) and the scheme does
    not run it, so CI never does; the README lists the folder under
    "tests". Removing a target means editing the project file by
    hand; a real launch test would add minutes to every CI run. An
    owner can say in an `agent-queue` issue which is wanted.
  - `saveLocationSharingPreference` is the one request that
    `LobbyViewBackendCoordinator` writes itself; all others go
    through `LobbyBackendService`. It moves with Q20's "location"
    part once Q20 is on `main`.
  - The value under the finger on the graph has three decimals
    ("0.412‰"), the rest of the screen two. U22 (#184) rewrites that
    line anyway.
  - CI still prints the last 200 lines of the build only (noted on
    2026-12-13, 2026-12-18 and 2026-12-20); no failure so far was
    unreadable.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All three were found by reading; none was reproduced
  on a phone.
- What a human must do: read the three items; delete, reorder or tag
  them as you see fit. For U25, tap the beer in the compact Dynamic
  Island once and see what happens. The agent starts Q23 and U24 on a
  later run once they are on `main`, and U25 when one of you has said
  what the tap does (or straight away, as written, if nobody says
  otherwise).
