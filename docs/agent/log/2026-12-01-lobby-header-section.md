# 2026-12-01: Q2 part 12, the lobby header as its own view

- Q2 splits `LobbyView.swift` one part per run. This part: the header at
  the top of the lobby screen (the lobby's name, the "ACTIVE" / "CLOSED"
  pill, "Reveal invite code", the code while it is shown, "Share invite
  code").
- New `LobbyHeaderSection`: draws those rows from six values that
  `LobbyView` hands over. The lines moved unchanged.
- `LobbyView` keeps the work: fetching the code, hiding it again after ten
  seconds, the three `@State` values. The file goes from 1,862 to 1,843
  lines on `main` (#94, part 11, takes another 49 off when it is merged;
  the two parts touch different places in the file and merge in either
  order).
- Nothing should look or behave differently.
- View code only, so no new unit tests (as parts 8 and 9). The share text
  is already covered by the `LobbyInvite` tests.
- What is left of Q2: the "Active Motion" pane, the graph and the map are
  still drawn inside `LobbyView`, and the state and the loading code could
  move into a view model. One part per run as before.
- Verified: build and unit tests in CI.
- Human check on a device:
  - Lobby screen: name and pill as before, for an open and a closed lobby.
  - "Reveal invite code" shows the code for ten seconds; "Share invite
    code" appears and opens the share sheet with the code in the text.
- Backlog: **not edited in this pull request.** The line "Part 12" belongs
  directly under "Part 11", which #94 adds and which is not merged yet;
  writing it here would make the two pull requests collide in
  `BACKLOG.md`. A later run adds the line once both are merged. Q2 itself
  stays open.
