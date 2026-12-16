# 2026-12-16: Q15, three colour names leave the theme

- `AeroTheme.amber` and `AeroTheme.dusk` (`AppVisualTheme.swift`) are
  deleted. They were the colours of "Leave Lobby", "Closing Time" and
  two slides until issue #147; since #148 and #150 are merged nothing
  reads them. Searched for `.amber` and `.dusk` in the app, the widget
  and both test targets: no use.
- `AeroTheme.leaf` was read in one place only, as the second entry of
  `chartPalette`. Its value now stands in that list like the other six
  tones, and the constant is gone, so a later screen cannot pick up a
  green outside the palette by its name. Searched for `.leaf`: no other
  use.
- Nothing a user sees changes: the second line of the graph has the
  same green (0.50, 0.88, 0.46), the list has the same eight colours in
  the same order.
- No logic, so no new test. The build is the check: a use that the
  search missed would not compile.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - A lobby with two or more members who have logged drinks: the first
    line of the graph is aqua, the second green, as before.
- Backlog: Q15 ticked.
