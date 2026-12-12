# 2026-12-12: issue #147, one palette for the Lobby Actions buttons

- Asked for in issue #147 by an owner: "some buttons have weird colors
  ie the red orange and green buttons in the lobby. Please choose a
  homogenous color palette to make the app look branded."
- The buttons meant are the four at the end of the lobby screen. Since
  2026-12-04 each glowed in a colour of its own: "Made it home" aqua,
  "Closing Time" violet, "Delete Lobby" red, "Leave Lobby" orange, and
  the "You made it home" line was green.
- The palette chosen, for this and the other pull requests under #147:
  the app has one accent, aqua, on the dark blue background, with white
  glass for everything else. A button is either the glossy aqua button
  (the main action) or plain glass. No button has a colour of its own.
  One warm tone stays (`AeroTheme.coral`), only as the colour of words:
  error lines, and the one action that cannot be undone for anybody.
- In this section:
  - "Made it home" is the glossy aqua button, the same as "Add Drink".
  - "Closing Time" and "Leave Lobby" are plain glass with white words.
  - "Delete Lobby" is plain glass too; only its words are coral.
  - "You made it home" is aqua on a quiet aqua pane, not green.
- Which button gets which look is one small function,
  `LobbyActions.emphasis(for:)`, with two tests.
- Words, sizes, order and what the buttons do are unchanged. The
  second confirming tap is unchanged.
- `AeroTheme.dusk` and `AeroTheme.amber` are still in the theme file:
  the slideshow and the profile screen use them until their own pull
  request under #147 is merged. A later run removes what nothing uses.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen the buttons on a screen yet. Please look
  before merging.
- Human check on a device:
  - As host of an open lobby: "Made it home" is the glossy aqua button;
    "Closing Time" and "Delete Lobby" are glass, and "Delete Lobby" is
    still told apart by its red words.
  - As a guest: "Leave Lobby" is glass with white words.
  - A greyed-out button (while "Sending...", or while closing) still
    reads as switched off.
  - Tap "Made it home": the aqua "You made it home" pane takes the
    button's place, same size.
  - If "Delete Lobby" should not be told apart at all, say so in #147;
    it is one line in `LobbyActions.emphasis`.
- Backlog: nothing to tick; the work is tracked in issue #147.
