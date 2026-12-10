# 2026-12-09: issue #128, no more outlines around panes and buttons

- Asked for in issue #128 by an owner: "Button and section borders mess
  with the futuristic look. Get inspired by the oura ring app".
- Every glass pane and every button in the app had a one-point white
  line drawn around it. They all came from four places in
  `AppVisualTheme.swift`, so this changes the whole app at once:
  - `aeroCard` (the panes on the hub, login, join, create and retry
    screens): the outline is gone. The light on the pane now runs
    softly over its whole height, and the shadow is a little deeper,
    so the pane still stands out from the background.
  - `AeroGlossButtonStyle` (the one main button per screen): outline
    gone; gradient, gloss and aqua glow stay.
  - `LiquidGlassButtonStyle` (every other button, also the app-wide
    default): the bright diagonal outline is replaced by light on the
    glass itself, and the white glow by a soft dark shadow.
  - `GlassProminentButtonStyle` is deleted. Nothing used it, and it
    was an outline and nothing else.
- `PreLobbyView`: the rows under "Your Lobbies" lose their outline. An
  open lobby is a pane of aqua light with a glow; a past one is a faint
  pane.
- The file's opening comment now states the rule ("No outlines"), so
  later work keeps to it.
- Not in this pull request, for later runs under #128: the smaller
  outlines that single sections draw themselves (the "2h / 5h / All"
  control, the status banner, the Buddy line, "Made it home" sent, the
  drink history pills, the empty-list emblem), and the Lock Screen
  buttons. Rings around photos (profile, map pins) are meant to stay.
- No logic changed, so there is no new test.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen this on a screen yet. Please look before
  merging; the one risk is a button that no longer stands out enough.
- Human check on a device:
  - Hub: the two panes and the "Join Lobby" / "Make Lobby" buttons
    have no line around them and are still clearly panes and buttons.
    "Make Lobby" (glass) is still readable as a button next to "Join
    Lobby" (aqua).
  - "Your Lobbies": an open lobby glows aqua, a past one is dim.
  - A lobby: "Closing Time", "Leave Lobby", "Aye" / "Neigh" and the
    buttons in the drink editor still look like buttons on the form's
    glass rows.
  - Login, "Join Lobby" and "Make Lobby" sheets: same check.
- Backlog: nothing to tick; the work is tracked in issue #128.
