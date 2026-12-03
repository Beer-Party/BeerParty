# 2026-12-01: issue #71, the "Edit Drink" sheet in the Aero look

- Asked for in issue #71 by an owner. The sheet that opens from "Edit" in
  "My Drinks Tonight" was the last sheet in the plain grey system form.
- Only `DrinkEditSheet.swift` changes, and only how it looks:
  - The Aero background, glass rows (`aeroRows()`) and the rounded
    typeface, as on the lobby screen behind it.
  - "Save" is the glossy main button and "Cancel" a glass button, side by
    side below the fields. They were plain text buttons in the bar at the
    top. This is the layout the "Join Lobby" and "Make Lobby" sheets get in
    #92, so the three sheets match once both are merged.
  - The line "Drinks can be edited or deleted for 15 minutes after they are
    added." is the footer of the pane instead of a pane of its own.
  - The system's grabber shows at the top of the sheet.
- No logic changed: the same three fields, the same limits, and "Save" is
  off in the same cases (saving, incomplete, the 15 minutes over). So no
  new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device (needs B27's database file applied, or "Save"
  reports that the 15 minutes are over):
  - Add a drink, open "My Drinks Tonight", tap "Edit": blue background,
    one glass pane with three fields, the line under it, two buttons.
  - Volume 33000 shows the red line and dims "Save".
  - "Cancel" closes without saving, "Save" saves and closes; each button
    reacts only to its own tap. Swiping down closes the sheet.
  - With the keyboard open on the smallest phone you have, the buttons can
    still be reached by scrolling.
- Backlog: nothing to tick; the work is tracked in issue #71.
