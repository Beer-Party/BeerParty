# 2026-12-12: issue #147, the palette in the other sections of the lobby

- Issue #147 asks for one colour palette, applied "to all areas". The
  palette is described in today's
  `2026-12-12-palette-lobby-actions.md`: aqua is the one accent, white
  glass for the rest, and coral only as a colour of words (errors,
  deleting). This is the same step for the lobby's other sections.
  It is independent of that pull request; either can be merged first.
- Green is gone from the lobby:
  - "You already voted." is aqua.
  - A past motion says "Passed" in aqua and "Did not pass" in quiet
    white (it was green and the system's red; a motion that did not
    pass is not an error).
  - Buddy: "level" has the same aqua as "ahead" and "behind".
  - Live BAC: the user's own bar runs from blue to aqua, not from aqua
    to green. The others' bars stay dimmer.
  - Member map: the user's own pin has a white ring, the others aqua.
    The name under the own pin still says "You".
- The system's red is gone: the lines under a field that say why a
  value is refused ("Add Drink", "Edit Drink", "Motion towards...") are
  the theme's coral.
- Drink history: "Delete" is coral words on plain glass, not a red
  capsule; "Edit" stays aqua. The private copy of the coral value in
  that file is replaced by `AeroTheme.coral`.
- Left as it is on purpose: the lines of the graph. Each member needs a
  colour that can be told from the others, so the graph keeps its eight
  tones (aqua first).
- View code only, no logic, so no new test.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - Vote on a motion: "You already voted." in aqua.
  - Past motions: "Passed" and "Did not pass" can be told apart.
  - Live BAC with two members: your own bar is clearly the brighter one.
  - Member map with two members sharing: your pin (white ring, "You")
    is easy to tell from the other (aqua ring), on light and dark map.
  - Type 5000 into "Volume (ml)": the line under it is coral and
    readable on the glass row.
  - Drink history, a fresh drink: "Delete" still looks tappable.
- Backlog: nothing to tick; the work is tracked in issue #147.
