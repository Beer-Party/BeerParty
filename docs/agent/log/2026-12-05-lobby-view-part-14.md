# 2026-12-05: Q2 part 14, the "Member Map" section as its own view

- Q2 splits `LobbyView.swift` one part per run. This part: the "Member
  Map" section, that is the map with a pin and photo for each member who
  shares a live location, the button that brings them back into view, the
  two switches "Share my location in foreground / background" and the two
  hint lines under them.
- New `MemberMapSection`: draws the section from the rows, the map's
  position, the two switches and two yes/no values for the hints. The
  lines moved unchanged, the photo on a pin (`mapAvatar`) with them.
- `LobbyView` keeps the work: which members are shown, moving the map
  (`frameVisibleMembers`), saving a changed switch
  (`updateLocationSharingPreference`), and ending the pause after "Made it
  home" when the first switch is touched. The file goes from 1,766 to
  1,679 lines.
- Nothing should look or behave differently.
- View code only, so no new unit tests (as parts 8, 9, 12 and 13).
- Other pull requests on the same file: #110 (line 1440), #111 (lines 922
  and 1096) and today's VoiceOver change for U16 (lines 492 to 510 and
  676 to 685; the photo function removed here began at line 687). Checked
  with trial merges of this branch with each of them: no conflict.
- Backlog: the lines for parts 12 and 13 are added as well. Their pull
  requests (#99, #102) left them out on purpose so as not to collide with
  #94, which is merged now. Q2 itself stays open: the graph is still
  drawn inside `LobbyView`, and the state and the loading code could move
  into a view model.
- Verified: build and unit tests in CI. Nobody has seen the map on a
  screen after this change.
- Human check on a device (two phones in one open lobby, both sharing):
  - Both pins with photo and nickname appear; the round button at the top
    right of the map brings both back into view.
  - Switch "Share my location in foreground" off: your pin goes away on
    the other phone, and the background switch is greyed out. On again:
    the pin comes back.
  - After "Made it home": the line "Not shared since you made it home..."
    shows under the first switch; off and on shares again.
  - With location refused in Settings: the line pointing to Settings
    shows.
  - App to the background and back: the map returns.
