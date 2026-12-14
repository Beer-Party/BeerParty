# 2026-12-12: issue #147, the palette on the Lock Screen

- Issue #147 asks for one colour palette, applied "to all areas". The
  palette is described in today's
  `2026-12-12-palette-lobby-actions.md`: aqua is the one accent, white
  glass for the rest.
- The Lock Screen activity already was dark blue, aqua and glass. One
  thing was not: the "LIVE" pill next to the lobby's name was green.
  It is aqua now, like the "ACTIVE" pill in the app after today's
  other pull request. The widget's own copy of the green is gone; the
  widget has no colour outside the palette any more.
- The drink buttons (glass) and "Aye" (glossy blue) / "Neigh" (glass)
  were already within the palette and are unchanged.
- Independent of today's three other pull requests for #147.
- View code only, no logic, so no new test.
- Verified: build and unit tests in CI. CI cannot show the Lock Screen.
- Human check on a device:
  - Switch "Lock Screen Quick Add" on and lock the phone: "LIVE" is
    aqua and readable next to the lobby's name, also on a bright
    wallpaper.
- Backlog: nothing to tick; the work is tracked in issue #147.
