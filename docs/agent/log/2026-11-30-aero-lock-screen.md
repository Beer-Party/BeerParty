# 2026-11-30: issue #71, the Lock Screen activity in the Aero look

- Asked for in issue #71 by an owner. The Lock Screen activity (the quick
  add buttons and the vote buttons of a motion) is the part of the app
  people see most often during an evening, and it was a plain grey strip.
- Only `BeerPartyWidget/BeerPartyWidgetLiveActivity.swift` changes, and
  only how it looks:
  - Background: the dark blue of the app with a soft aqua light from the
    upper left, instead of a faint black tint.
  - Top line: a small aqua mug, the lobby name in the rounded typeface,
    and a green "LIVE" pill at the right.
  - The quick add buttons are glass with a gloss on the upper half and a
    light edge; emoji and "Custom" as before.
  - A motion: "Aye" is the glossy blue button of the app, "Neigh" a glass
    one, so the two are told apart at a glance.
  - Dynamic Island: the smallest form shows the aqua mug instead of a drop.
    The expanded form gets the new buttons; its layout is unchanged.
- The widget cannot see the app's theme file (`AppVisualTheme.swift` is
  not part of the widget target), so six colour values are repeated at the
  top of the file as `LockScreenAero`, with a note to keep them in step.
  Sharing the file would mean a project-file change, left out to keep this
  small.
- "LIVE" is new wording. The activity only exists while quick add is on
  for an open lobby, and it is ended when the lobby closes (B11, B20), so
  the word is true whenever it is shown. Say so if you want it gone.
- No logic changed: the buttons run the same intents with the same
  arguments, and what is shown when (motion, custom button) is as before.
  So no new unit tests.
- Verified: build and unit tests in CI (the widget target is built with
  the app). CI cannot show a Lock Screen, and this workspace cannot run
  the app, so nobody has seen this yet. Please look before merging.
- Human check on a device (lobby screen, "Widget" switch on, then lock the
  phone):
  - The activity is dark blue from edge to edge with rounded corners, no
    lighter box inside it; name, "LIVE" and all buttons are readable, also
    over a bright wallpaper and in the always-on dimmed state.
  - Tapping 🍺 adds a beer as before; a custom button still shows as
    "Custom".
  - With a motion open: "Aye" (blue) and "Neigh" (glass) appear above the
    drink buttons and each casts its vote.
  - iPhone with a Dynamic Island: small form 🍺 and 💧, long press shows
    the buttons; when another activity is running too, the mug is the
    small round form.
- Backlog: nothing to tick; the work is tracked in issue #71.
