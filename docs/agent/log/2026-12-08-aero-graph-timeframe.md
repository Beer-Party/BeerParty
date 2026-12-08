# 2026-12-08: issue #71, the graph's "2h / 5h / All" control

- Asked for in issue #71 by an owner. The log of 2026-12-06 named this
  control as one of the two next parts of the lobby screen (the other,
  the map pins, is today's #121).
- The control above the intoxication graph was the system's grey
  segmented picker, the last piece of plain system grey on the lobby
  screen's upper half. It is now `AeroSegmentedControl`: the three words
  side by side on a track of dark glass, the chosen one on a glossy aqua
  pill made like the theme's main button.
- New `AeroSegmentedControl` (`Core/Services`), written for any short
  list of options so other screens can use it (the "kg / lbs" choice on
  the profile is a candidate).
- `BACTimeframe` moved out of `LobbyView` into its own file, unchanged,
  plus one addition: what VoiceOver says ("Last 2 hours", "Last 5
  hours", "Everything" instead of "2 h", "5 h", "All"). Tests in
  `BACTimeframeTests`. VoiceOver also hears "Timeframe" for the group
  and "selected" on the chosen option.
- Choosing an option does what it did: the graph shows that window, and
  a pinch zoom and a long-press read-out are reset.
- Q2 (splitting `LobbyView`): its next part would move the whole graph
  section, these lines included, so it was not done today as well; see
  today's Q2 log for what was done instead.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen this on a screen yet. Please look before
  merging.
- Human check on a device (a lobby with a few drinks over some hours):
  - The control shows "2h", "5h", "All"; "All" has the aqua pill at
    first.
  - Tap each: the pill moves to it and the graph changes its window.
    Each third of the control takes its own tap (a tap on "2h" must not
    choose another one).
  - Pinch the graph, then tap an option: the zoom is reset.
  - Large text (Settings, Accessibility): the three words still fit.
- Backlog: nothing to tick; the work is tracked in issue #71.
