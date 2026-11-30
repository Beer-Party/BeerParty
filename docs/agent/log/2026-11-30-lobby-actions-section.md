# 2026-11-30: Q2 part 11, the "Lobby Actions" section as its own view

- Q2 splits `LobbyView.swift` one part per run. This part: the section with
  "Made it home", "Closing Time", "Delete Lobby" and "Leave Lobby".
- New `LobbyActions` (no UI): from what the lobby screen knows (host or
  guest, lobby open or closed, "made it home" sent or being sent, an action
  under way, which button has had its first tap) it gives the list of
  buttons, their words and whether each is off. These were `if`s spread
  through the view.
- New `LobbyActionsSection`: draws that list. The glass button with its
  coloured glow moved here from `LobbyView` unchanged.
- `LobbyView` hands over the state and one closure; the work (sending,
  closing, deleting, leaving, the second confirming tap and its eight
  seconds) stays where it was. The file goes from 1,862 to 1,813 lines.
- Nothing should look or behave differently. One condition was dropped
  because it could never be true: "Closing Time" was switched off "when the
  lobby is closed", but it is only shown while the lobby is open.
- Tests: `LobbyActionsTests` (guest, host, closed lobby, after "made it
  home", while sending, when it can no longer be sent, the words after the
  first tap, everything off while an action runs).
- What is left of Q2: the header, the graph and the map are still drawn
  inside `LobbyView`, and the state and the loading code could move into a
  view model. One part per run as before.
- Verified: build and unit tests in CI.
- Human check on a device:
  - As a guest: "Made it home" and "Leave Lobby" look as before; "Leave
    Lobby" needs the second tap ("Confirm Leave Lobby").
  - As the host: "Made it home", "Closing Time", "Delete Lobby"; after
    closing, "Closing Time" is gone. Each needs its second tap.
  - After "Made it home": the green "You made it home" line replaces the
    button.
- Backlog: Q2 part 11 added and ticked; Q2 itself stays open.
