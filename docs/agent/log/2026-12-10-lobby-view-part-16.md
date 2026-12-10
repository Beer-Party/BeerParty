# 2026-12-10: Q2 part 16, the graph section is its own view

- Backlog item Q2, part 16. The "Lobby Intoxication Graph" section (the
  "2h / 5h / All" control, the chart, the long press and the pinch) was
  the last large piece of screen still written out inside
  `LobbyView.body`: about 150 lines, plus two helper functions.
- It is now `BACGraphSection`
  (`BeerParty/Features/Lobby/Views/BACGraphSection.swift`). The lobby
  screen hands it the BAC values and its clock:
  `BACGraphSection(snapshot: snapshot, now: now)`.
- The five `@State` properties that only the graph used (chosen
  timeframe, pinch length, pinch start, point under the finger, long
  press active) moved with it. Nothing else on the lobby screen read or
  wrote them. `LobbyView` no longer imports Charts.
- The code of the section is moved as it was, with one exception: the
  limits of a pinch ("never less than 20 minutes, never more than the
  timeframe holds") were a line inside the gesture and are now
  `BACGraphWindow.pinchedDuration`, with six new tests in
  `BACGraphWindowTests`. For every real pinch the result is the same
  as before.
- `LobbyView.swift`: 1,639 lines before, 1,431 after.
- One thing that changes in theory: the graph's state now belongs to
  the section and not to the screen. The section is always part of the
  form, so the chosen timeframe should stay while the screen is open,
  as before. Worth one look on a device (below).
- Left for Q2: the state and loading code (a view model). That is the
  part that needs the most care; it should be cut into steps (for
  example: motions first), one per run.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device, in a lobby with a few drinks:
  - The graph looks as before: lines, names at the right end, grid.
  - "2h", "5h", "All" change the window. Choose "2h", scroll to the
    bottom of the lobby screen and back: it still says "2h".
  - Pinch: the window gets shorter and longer, and stops at about 20
    minutes and at the whole timeframe.
  - Long press and drag: the dot follows, and name, time and value
    appear under the graph; they go when the finger lifts.
- Backlog: Q2 part 16 added and ticked.
