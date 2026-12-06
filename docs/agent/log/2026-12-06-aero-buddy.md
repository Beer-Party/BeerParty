# 2026-12-06: issue #71, the Buddy section

- Asked for in issue #71 by an owner. The logs of 2026-12-04 and
  2026-12-05 named "Buddy" as the next plain part of the lobby screen:
  three lines of text under a picker.
- `BuddySection.swift`:
  - The headline ("You are ahead of Sam.") has a small glossy bubble in
    front of it with a sign: an arrow up for ahead, an arrow down for
    behind, an equals sign for level. Ahead and behind are both aqua,
    since neither is the "good" one; level is the theme's green.
  - The two numbers stand side by side, large, each in a small pane of
    glass with its meaning underneath: "0.25‰ / BAC difference" and "1.50
    / standard beers behind".
  - The picker's chosen name is aqua, not the system's blue.
  - "Buddy comparison appears once another member joins." has a dimmed
    bubble in front of it.
- The words and the numbers are the same as before, apart from "About",
  which is gone from the beers line on screen. VoiceOver reads the pane
  as one sentence group, as before: "You are behind Sam. BAC difference
  0.25 per mille. About 1.50 standard beers behind."
- `BuddyComparisonData` has three small additions for this, with tests in
  `BuddyComparisonTests`: `standing` (ahead, behind, level), the caption
  under the beers number, and the VoiceOver sentence.
- Other open pull requests: none touches these three files.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen this on a screen yet. Please look before
  merging.
- Human check on a device (a lobby with two members and a few drinks):
  - Choose the other member under "Buddy": the bubble, the headline and
    the two panes appear; the numbers match what the old lines said.
  - With equal BAC (both at 0.00, before any drink): green bubble with an
    equals sign, "neck-and-neck".
  - Choose "None": the pane goes away.
  - Large text (Settings, Accessibility): the two panes stay side by side
    and the captions wrap without being cut off.
- Next under #71, for a later run: the names under the map pins and the
  graph's "2h / 5h / all" control.
- Issue #70 (older, so it would come first): nothing was done, for the
  same reason as on 2026-12-05. Apple, Google and the email code are in,
  the sign-out work is in #106, nobody has said in the issue which
  further methods are wanted, and deleting an account (S7) needs an
  owner's decision.
- Backlog: nothing to tick; the work is tracked in issue #71.
