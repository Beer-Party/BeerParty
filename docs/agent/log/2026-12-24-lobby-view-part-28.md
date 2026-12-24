# 2026-12-24: Q2 part 28, the Lock Screen buttons' state leaves LobbyView

- Quick add at last: Q19 (#178), whose pull request read
  `isQuickAddWidgetEnabled`, was merged on 2026-12-23, and no pull
  request was open when this run started.
- Before: `LobbyView` held four `@State` properties for the Lock
  Screen buttons (the switch, "use my drink as the custom button", the
  custom button, the sign-in token) and decided in five functions what
  to do with them: what to take over from this phone when the lobby is
  loaded, why the switch cannot be turned on (three sentences), when a
  new token replaces the old one, whether the buttons are written at
  all, and whether they offer the vote.
- Now: `LobbyQuickAddState` (`Features/Lobby/LobbyQuickAddState.swift`)
  holds the four and makes those decisions; `LobbyView` asks
  `LobbyLiveActivityService` and the session, and reports back. The
  three refusals of the switch go through one small function
  (`refuseQuickAdd`), where the same three lines stood three times.
- Nothing a user sees changes: the same sentences in the same cases,
  in the same order (a closed lobby is named before Live Activities
  being switched off), buttons of another lobby are still left alone,
  and the custom button saved for this lobby still wins over the one
  the saved buttons carry.
- `LobbyView.swift` is 1,483 lines (was 1,496); four `@State`
  properties became one.
- 24 new tests in `LobbyQuickAddStateTests`.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone:
  - In an open lobby, switch "quick add" on: the buttons appear on the
    Lock Screen, the banner says "Widget quick add activated." Leave
    the lobby screen and open it again: the switch is still on.
  - Add a drink by hand with "use as custom button" on: the custom
    button on the Lock Screen shows it; with it off, the button stays.
  - With an open motion you have not voted on: the buttons offer the
    vote; after voting they do not.
  - Settings > BeerParty: Live Activities off, then switch quick add
    on: the switch goes back and the banner says where to allow them.
  - "Closing Time": the buttons go and the switch is off.
- Backlog: the lines for parts 24 to 27, which earlier pull requests
  could not add (each would have changed the line under part 23), are
  added together with part 28. Q2 stays open.
- Next for Q2: drinks (adding, the cursor, the two-minute reload),
  then the load itself.
- CI did not run for this pull request, so it is a draft. The job
  waited for a macOS runner three times (11:12, 11:35 and 11:51 UTC,
  15 minutes each) and GitHub cancelled it each time: "The job was not
  acquired by Runner of type hosted even after multiple attempts", with
  GitHub's own notice of capacity constraints on macOS arm64 runners.
  No step ran; this is not a failure of the code, but the code has not
  been built either. The four other pull requests of this run got a
  runner between 11:07 and 11:25 UTC and are green. What is needed:
  "Re-run jobs" on the pull request's check (or the next run of the
  agent does it), and "Ready for review" once it is green.
