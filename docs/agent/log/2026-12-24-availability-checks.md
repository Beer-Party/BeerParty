# 2026-12-24: Q23, eleven version checks that could never fail are gone

- Before: the app, the widget and both test targets are built for iOS
  26.2 and later (`IPHONEOS_DEPLOYMENT_TARGET`, four times in the
  project file, all 26.2), but the code still asked for iOS 16.2
  (`LobbyLiveActivityService`, twice as `if #available` and twice as
  `@available`; `LobbyQuickAddActivityAttributes`) and for iOS 17
  (the four intent types in the widget's `AppIntent.swift`;
  `motionVoteButton` and `quickButton` of
  `BeerPartyWidgetLiveActivity`). The last two each had an `else`
  that drew the button as plain text nobody could tap; no phone that
  can install the app ever took it.
- Now: the eleven checks and the two `else` branches are gone (27
  lines fewer). What stays is exactly what ran before on every phone:
  the bodies of the `if` branches, unchanged apart from their
  indentation.
- Nothing a user sees changes. No test: there is no logic left to
  test; the build is the check.
- U6 (`needs-owner`) asks whether older phones should be let in. If
  the owners ever choose a version below iOS 17, the compiler will
  name each of these places again; down to iOS 17 nothing is needed.
- Verified: build (app and widget) and unit tests in CI. Not tried on
  a phone.
- Human check on a phone:
  - Switch quick add on in a lobby: the buttons appear on the Lock
    Screen and in the Dynamic Island, look as before, and a tap adds a
    drink.
  - With an open motion: "Aye" and "Neigh" appear and a tap votes.
  - "Closing Time" or leaving: the buttons go.
- Backlog: Q23 ticked.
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
