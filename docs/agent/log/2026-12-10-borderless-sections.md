# 2026-12-10: issue #128, the last outlines go (lobby sections and Lock Screen)

- Asked for in issue #128 by an owner: "Button and section borders mess
  with the futuristic look." Yesterday's pull request #131 took the
  outlines off the panes and buttons that the theme file draws. Its log
  listed what was left: the smaller outlines that single sections draw
  themselves, and the Lock Screen buttons. This is that list.
- Outlines removed, and what holds the shape instead:
  - "2h / 5h / All" control (`AeroSegmentedControl`): the track is a
    little darker; the chosen pill keeps its gloss and aqua glow.
  - Status banner at the bottom of the lobby (`LobbyStatusBanner`):
    aqua light on the upper half of the glass and a slightly deeper
    shadow, instead of the aqua line.
  - Buddy section, the two figures: a slightly brighter pane.
  - "Made it home" sent line: a slightly stronger green pane.
  - Drink history: the round symbol in front of each drink and the
    "Edit" / "Delete" chips.
  - The small glossy bubbles in front of lines (`AeroBubble`) and the
    party bubble of the empty "Your Lobbies" list.
  - Member map: the line around the map, around the re-centre button
    (it has a soft shadow now) and around the name under each pin.
  - Lock Screen and Dynamic Island: the five drink buttons and the
    "Aye" / "Neigh" buttons.
- Kept on purpose, as said in #131: the rings around photos (profile
  screen, map pins). On the map the ring is also what tells the user's
  own pin (green) from the others (aqua).
- Left: the thin rim on the mug orb of the login screen. `LoginView` is
  being reworked by the open pull request #130; it is one line, for a
  run after #130 is merged.
- After this and #131, no pane, button or chip in the app draws a line
  around itself. What #128 also asks ("make everything seem a little
  more modern", "get inspired by the Oura ring app") has no further
  step planned that can be done without seeing the app; see "What a
  human must do".
- View code only, no logic, so no new test.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen these screens yet. Please look before
  merging; the risk is a chip or figure that no longer stands out
  enough from the row behind it.
- Human check on a device:
  - Lobby with drinks: the "2h / 5h / All" control still reads as a
    control, and the chosen option is clear.
  - Add a drink: the banner at the bottom is readable over the form
    while scrolling.
  - Buddy section: the two figures still read as two panes.
  - Drink history: "Edit" and "Delete" still look tappable.
  - Member map: names under the pins are readable on light and dark
    map areas; the re-centre button is visible on a light map.
  - Lock Screen quick add: the drink buttons are still clearly
    buttons, also on a bright wallpaper, and in the Dynamic Island.
- What a human must do: after looking at #130, #131 and this one on a
  phone, say in #128 (or a new `agent-queue` issue) which screens
  still look clunky, ideally with a screenshot. Without that the next
  runs have nothing concrete left to take from #128.
- Backlog: nothing to tick; the work is tracked in issue #128.
