# 2026-12-01: issue #71, the last two buttons of the lobby in the old look

- Asked for in issue #71 by an owner. The lobby screen got the Aero look
  in #79, except for the "Add Drink" and "Motions" sections, which other
  pull requests were editing that day. This finishes them.
- `AddDrinkSection.swift`: "Add Drink" is the glossy main button of the
  theme (aqua running into blue, white text). It was a plain glass button
  that looked the same whether or not it could be used; the glossy one
  greys itself while the form is incomplete.
- `MotionsSection.swift`:
  - "Create Motion" is a glass button with white text, dimmed while it
    cannot be used. It was the system's solid indigo button, the last
    purple thing on the screen.
  - "Passed" under a past motion uses the theme's green, as "You already
    voted" does.
  - The four conditions that switch "Create Motion" off moved into one
    property, `canCreate`, so the dimming and the switching-off cannot
    drift apart. The conditions are the same.
- A decision, say so if you want it otherwise: the theme's note says "one
  glossy button per screen", and "Aye" is glossy too while a motion is
  open. On this long screen the two are never in view together with a
  third, and both are what the screen is for at that moment, so both stay
  glossy; "Neigh" and "Create Motion" are glass.
- No logic changed, so no new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device (open lobby):
  - "Add Drink": greyed with an empty form; glossy blue once name, volume
    and ABV are filled in; adds the drink on a tap, and shows "Adding..."
    for a moment.
  - "Create Motion": dimmed while the destination is empty or a motion is
    open, glass with white text otherwise; creates the motion on a tap.
  - "Past Motions": "Passed" in green, "Did not pass" in red, readable.
- Backlog: nothing to tick; the work is tracked in issue #71.
