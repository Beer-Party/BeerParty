# 2026-12-08: Q2 part 15, the two taps of "Closing Time", "Delete Lobby" and "Leave Lobby"

- Q2 splits `LobbyView.swift` one part per run. The part the last log
  named, the graph section, was not taken today: today's #122 (issue
  #71, which comes first) changes the control at the top of that section,
  and moving the section would change the same lines. This part is from
  the other half of what is left, the screen's state.
- The three buttons each ask for a second tap within eight seconds.
  `LobbyView` held that as three yes/no values and three timer tasks,
  with the same fifteen lines written out three times.
- New `TwoTapConfirmation` (plain value, no UI, no clock): which button
  is armed, what a tap leads to ("armed, show this prompt" or
  "confirmed"), the three prompts, and what happens when the eight
  seconds are over. Ten tests in `TwoTapConfirmationTests`.
- `LobbyView` keeps one value and one timer task, and one small function
  (`isConfirmingTap`) that the three actions call. Six `@State`
  properties became two; the file goes from 1,687 to 1,654 lines.
- Two things behave slightly differently, both on purpose:
  - Only one button can be armed at a time. Before, a host could arm
    "Closing Time" and "Delete Lobby" together; now the first tap on the
    second one puts the first back to normal. (A guest only has "Leave
    Lobby", so nothing changes for guests.)
  - When deleting fails (no connection), "Delete Lobby" goes back to
    normal at once and wants two taps again. Before, it stayed on
    "Confirm Delete Lobby" for what was left of the eight seconds.
- The eight seconds are still run by the screen (a task that sleeps).
  Each first tap gets a number, and the timer reports back with it, so
  eight seconds started by an earlier tap cannot switch a later one off.
- Other pull requests on the same file today: #121 (one line at 343) and
  #122 (lines 14 to 34 and 194 to 199). This one changes lines 59 to 64,
  391 to 393, 561 to 566, 1011 to 1013 and 1545 to 1634. Checked with a
  trial merge of the three branches together: no conflict.
- Verified: build and unit tests in CI. Nobody has tried the buttons on a
  screen after this change.
- Human check on a device:
  - As a guest: "Leave Lobby" turns into "Confirm Leave Lobby" and the
    line about the drinks appears; after eight seconds without a tap it
    reads "Leave Lobby" again. Tap twice quickly: you leave.
  - As the host: the same for "Closing Time" (the lobby closes on the
    second tap) and for "Delete Lobby" (the lobby is deleted and the
    screen closes).
  - As the host: tap "Closing Time" once, then "Delete Lobby" once:
    "Closing Time" is back to normal and "Confirm Delete Lobby" shows.
- Backlog: a line for part 15 under Q2. Q2 itself stays open: the graph
  is still drawn inside `LobbyView`, and the state and the loading code
  could move into a view model.
