# 2026-12-12: issue #147, the palette outside the lobby

- Issue #147 asks for one colour palette, applied "to all areas". The
  palette is described in today's
  `2026-12-12-palette-lobby-actions.md`: aqua is the one accent, white
  glass for the rest, coral only as a colour of words. This is the
  step for the screens outside the lobby and for the theme file. It is
  independent of today's two lobby pull requests; any order of merging
  works.
- What changed:
  - The "ACTIVE" pill (list of lobbies, lobby header) is aqua, not
    green. "CLOSED" stays quiet white.
  - The background of every screen: the soft light at the bottom is
    aqua, not green.
  - The slideshow before the first sign-in: all three pages glow in
    aqua. The second was orange and the third violet.
  - Profile: "Remove photo" / "Use saved photo" is aqua, not orange.
  - The lines that say why a value is refused (nickname, lobby name,
    weight, age) are the theme's coral, not the system's red.
- The theme file (`AppVisualTheme.swift`) now says what the palette
  is, at its top. `amber` and `dusk` are marked as no longer part of
  it. They cannot be deleted here: until #148 is merged the Lobby
  Actions buttons on `main` still use them, and this pull request has
  to build on its own. `leaf` stays for the second line of the graph.
- Left as it is on purpose: the lines of the graph (members must be
  told apart) and the Lock Screen (its own pull request today).
- View code only, no logic, so no new test.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - "Your Lobbies" with an open lobby: the aqua "ACTIVE" pill is still
    readable on the aqua pane of that row. This is the one place where
    accent lies on accent; say so in #147 if it disappears.
  - Sign out and tap through the three slides: all aqua, and the dot
    of the current page is still clear.
  - "Edit Profile", choose a new photo: the aqua line under it reads
    as something to tap.
  - Type 900 as weight: the coral line under it is readable.
- What a human must do: nothing besides looking. A later run removes
  `amber` and `dusk` once #148 and this are merged (added to the
  backlog in today's backlog pull request).
- Backlog: nothing to tick; the work is tracked in issue #147.
