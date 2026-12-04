# 2026-12-04: issue #71, the Lobby Actions buttons

- Asked for in issue #71 by an owner. The four large buttons at the end of
  the lobby screen ("Made it home", "Closing Time", "Delete Lobby", "Leave
  Lobby") were the last part of that screen still glowing in the system's
  own blue, purple, red and orange, and "You made it home" was the
  system's green. Next to the aqua and glass of everything above them they
  looked like another app.
- `AeroTheme` has three new colours for this: `coral` (ends something for
  everyone), `amber` (concerns only you, look twice) and `dusk` (the end of
  the evening).
- `LobbyActionsSection`: "Made it home" glows aqua, "Closing Time" dusk,
  "Delete Lobby" coral, "Leave Lobby" amber. The tint is a little stronger
  at the top of each button and fades downwards. "You made it home" is the
  theme's green in a quiet green pane of the same size as the buttons, so
  the section does not jump when the button turns into the line.
- Words, sizes, order and what the buttons do are unchanged, and so is
  which button means what: warm colours still mark the two that take
  something away.
- No logic changed, so no new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen these colours on a screen yet. Please look before
  merging; the three colour values are in one place (`AppVisualTheme.swift`)
  if one of them is off.
- Human check on a device:
  - As host of an open lobby: "Made it home" (aqua), "Closing Time" (soft
    violet), "Delete Lobby" (coral red). White text readable on all three.
  - As a guest: "Leave Lobby" is amber, and its white text is still easy
    to read (amber is the lightest of the four; say so if it is not).
  - Tap "Made it home": the green pane with "You made it home" takes the
    button's place, same width as the buttons.
  - The second confirming tap on "Closing Time", "Delete Lobby" and "Leave
    Lobby" works as before.
- Next under #71, for a later run: "Drink History" and "Buddy" are plain
  text rows; the names under the map pins are bare text on the map, and
  the graph's "2h / 5h / all" control is the system's own.
- Backlog: nothing to tick; the work is tracked in issue #71.
