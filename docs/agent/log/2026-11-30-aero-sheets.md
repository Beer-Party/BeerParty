# 2026-11-30: issue #71, the "Join Lobby" and "Make Lobby" sheets

- Asked for in issue #71 by an owner. These two sheets open from the hub
  and were still the plain grey system form with blue system buttons.
- `LobbyLoginView.swift` ("Join Lobby") and `MakeLobbyView.swift` ("Make
  Lobby") change, and only how they look:
  - The Aero background, glass rows (`aeroRows()`) and the rounded
    typeface, as on the hub and the lobby.
  - "Join" and "Create" are the glossy main button, "Cancel" a glass
    button, side by side below the fields, without a grey row behind them.
  - The title is small and inline, and both sheets show the system's own
    grabber at the top.
- Two small things besides colour, say so if you want them otherwise:
  - "Join Lobby" had a hand-drawn grabber with the words "Swipe down to
    close". It is replaced by the system grabber; the "Cancel" button is
    still there.
  - "Join Lobby" has a line under the fields: "Ask the host for the invite
    code. Capital and small letters do not matter." (true since U10).
- No logic changed (fields, limits, joining and creating are as they
  were), so no new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device:
  - Hub, "Join Lobby": blue background, one glass pane with two fields,
    the line under it, two buttons. "Join" is dimmed until both fields are
    filled. A wrong code shows its message in a second glass pane.
    "Cancel" closes; "Join" joins. Each button reacts only to its own tap.
  - Hub, "Make Lobby": the same look with three fields. A nickname of 30
    letters shows the red line and dims "Create". "Create" opens the new
    lobby.
  - Swiping down closes either sheet.
  - Large text (Settings, Accessibility): nothing is cut off.
- Backlog: nothing to tick; the work is tracked in issue #71.
