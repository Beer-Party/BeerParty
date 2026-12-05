# 2026-12-05: issue #71, the Drink History rows

- Asked for in issue #71 by an owner. The log of 2026-12-04 named "Drink
  History" as the next plain part of the lobby screen: text rows with the
  system's own blue "Edit" and red "Delete" links.
- `DrinkHistorySection.swift`, the only file changed:
  - Each drink has a small glossy bubble in front of its name, made like
    the theme's main button: blue with a mug for a drink with alcohol,
    quiet glass with a drop for water and anything else at 0 %.
  - The time sits in a quiet capsule at the right.
  - "Edit" and "Delete" are small capsules of tinted glass with a symbol
    (aqua pencil, warm red bin) in line with the drink's name. While a
    drink is being saved or deleted its two capsules are dimmed.
  - The heading "My Drinks Tonight" shows the number of drinks in an aqua
    capsule instead of in brackets; the arrow that opens the list is aqua.
  - "No drinks logged yet." has a dimmed bubble in front of it.
- The words, the order, which drinks can be changed, and what "Edit" and
  "Delete" do are unchanged. VoiceOver still reads the heading as "My
  Drinks Tonight (3)".
- The red of "Delete" is the same tone as `AeroTheme.coral`, which #107
  adds to the theme. That pull request is not merged, so the value is
  repeated in this file with a note; a later run can point it at the
  theme once both are in.
- No logic changed, so no new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen this on a screen yet. Please look before
  merging.
- Human check on a device (an open lobby with a beer and a water added in
  the last 15 minutes, and one older drink):
  - Open "My Drinks Tonight": the number in the capsule is right; the
    beer has a blue bubble with a mug, the water a glass bubble with a
    drop.
  - The two new drinks show "Edit" and "Delete"; the older one does not.
  - "Edit" opens the sheet; "Delete" removes the drink. Tapping one of
    the two does not trigger the other, and tapping the row elsewhere
    does nothing.
  - Large text (Settings, Accessibility): name and time are still
    readable and the capsules do not overlap.
- Next under #71, for a later run: the "Buddy" rows, the names under the
  map pins, and the graph's "2h / 5h / all" control.
- Issue #70 (older, so it would come first): nothing was done. Apple,
  Google and the email code are in and the sign-out work is in #106;
  nobody has said in the issue which further methods are wanted, and
  deleting an account (S7) needs an owner's decision.
- Backlog: nothing to tick; the work is tracked in issue #71.
