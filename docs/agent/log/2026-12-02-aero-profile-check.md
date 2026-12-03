# 2026-12-02: issue #71, the two screens of the profile check

- Asked for in issue #71 by an owner. Between signing in and the hub the
  app asks whether the user has a profile. Two small screens belong to
  that, and both were still the system's own: a grey spinner with
  "Checking profile...", and, when there is no connection, the system's
  "unavailable" layout with a solid system button. The log of 2026-12-01
  named the second as the next step of #71.
- New `ProfileCheckViews.swift` with the two views; `RootView` uses them.
  Only how they look changes:
  - The spinner is larger and aqua, the line under it in the rounded
    typeface.
  - "Couldn't load your profile" is one glass pane in the middle of the
    screen: an aqua symbol, the title, the line "Check your connection and
    try again." and "Try again" as the glossy main button. The words are
    the same as before.
- Both lie on the Aero background that the app already draws behind them.
- No logic changed ("Try again" asks again exactly as before), so no new
  unit tests.
- Not done here: this screen has no "Sign out". That belongs to issue #70
  and is left for a later run, after this is merged, because it changes
  the same lines.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device:
  - Close the app fully, switch on flight mode, open the app: the glass
    pane appears, readable, centred, not touching the screen edges.
  - Flight mode off, "Try again": the aqua spinner for a moment, then the
    hub.
  - Large text (Settings, Accessibility): the pane grows and nothing is
    cut off.
- Backlog: nothing to tick; the work is tracked in issue #71.
