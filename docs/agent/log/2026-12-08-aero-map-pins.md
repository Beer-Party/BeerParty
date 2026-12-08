# 2026-12-08: issue #71, the pins on the member map

- Asked for in issue #71 by an owner. The log of 2026-12-06 named the
  names under the map pins as the next part of the lobby screen.
- `MemberMapSection.swift`:
  - A pin is the member's photo in a ring that runs from white into
    colour, with a soft glow, and the name under it on a small pane of
    dark glass with a coloured rim. Before, the name was plain small text
    straight on the map, hard to read over streets and parks.
  - The user's own pin is green and is called "You"; everyone else is
    aqua and carries the nickname.
  - The map's own title under each pin is switched off
    (`annotationTitles(.hidden)`). As far as can be told without a
    screen, the name stood there twice before: once as the map's grey
    title and once as the app's text.
  - The map's frame has the bright upper edge of the other glass panes;
    the re-centre button is aqua with a light rim.
  - "Map pauses while app is in background." and "No live member
    locations yet." have a dimmed bubble in front, as the Buddy section's
    empty line has.
- New `AeroBubble` (`Core/Services/AeroBubble.swift`): the small glossy
  bubble with a symbol, which `BuddySection` drew for itself. Buddy now
  uses the shared one; it looks the same.
- New `MemberMapPins`, with tests in `MemberMapPinsTests`: the name under
  a pin ("You" or the nickname) and what VoiceOver says for a pin, for
  example "Sam, location from 2 minutes ago". Before, VoiceOver got the
  nickname only.
- `LobbyView.swift`: one line, it passes the user's id to the section.
- Nothing changes in what is shown on the map or when; only how.
- No pull request was open when this was written. Today's other pull
  requests touch other lines of `LobbyView.swift`.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen this on a screen yet. Please look before
  merging.
- Human check on a device (two phones in one open lobby, both sharing):
  - Each pin shows the photo in a coloured ring and the name once, on a
    dark pane. Your own pin is green and says "You".
  - A member without a photo has the white person symbol in the ring.
  - The names stay readable when the map is zoomed far out and in the
    map's light and dark colours.
  - The round button at the top right still brings everyone into view.
  - Switch sharing off on both phones: "No live member locations yet."
    with its bubble.
- Next under #71, for a later run: the graph itself (line labels and the
  read-out under a long press).
- Backlog: nothing to tick; the work is tracked in issue #71.
