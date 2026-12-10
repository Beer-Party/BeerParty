# 2026-12-10: issue #128, the weight unit choice in the app's own look

- Issue #128 asks to "make everything seem a little more modern". Found
  while reading the screens for it: the profile screen ("Your Profile"
  and "Edit Profile") still chose between "lbs" and "kg" with the
  system's segmented control, a grey bar on the glass row. It was the
  last one in the app; the graph's "2h / 5h / All" got the app's own
  control on 2026-12-08 (#122).
- The choice now uses that same control (`AeroSegmentedControl`): dark
  glass track, the chosen unit a glossy aqua pill.
- VoiceOver says "Pounds" and "Kilograms" for the two options, and
  "Weight unit" for the control, instead of spelling "l b s".
- Nothing else changes: switching the unit still converts the number in
  the field, and the weight is still saved in pounds.
- Independent of today's other pull request for #128 (the outlines):
  that one changes how the control is drawn, this one where it is
  used. Either can be merged first.
- View code only, no logic, so no new test.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - "Edit Profile": under the weight field, "lbs" and "kg" side by side
    in the app's look; the saved unit is the chosen one.
  - Type 80 with "kg" chosen, tap "lbs": the field shows 176. Tap "kg":
    80.0.
  - Each option takes its own tap (a tap on "kg" must not also choose
    something else in the row).
- Backlog: nothing to tick; the work is tracked in issue #128.
