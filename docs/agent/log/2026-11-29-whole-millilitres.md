# 2026-11-29: B28, a drink of 33.5 ml or 100 % can be saved

- Before: the `drinks` table holds the volume as a whole number
  (`integer`) and the ABV with two decimals up to 99.99 (`numeric(4,2)`);
  both were read again today from the live table's structure (read only).
  The app sent whatever was typed. "Add Drink" with 33.5 ml, or with ABV
  100 (which the app's own limit allows), was refused by the database and
  the user only saw "Couldn't add the drink".
- Now: `DrinkAmounts` turns a volume and an ABV into what the table can
  hold: the volume rounded to whole millilitres (never down to 0), the ABV
  with two decimals and 99.99 for anything from there up to 100.
- Where it is used:
  - `DrinkDraft` (the "Add Drink" form and the "Edit Drink" sheet): the
    values the form hands on are already the saved ones, so the status
    line, the BAC and the widget's custom button agree with the database.
  - `CreateDrinkRequest` and `UpdateDrinkRequest`: they write the volume as
    an integer and the ABV capped, whoever built the request. This is the
    last step before the network, so it also covers the quick-add buttons.
  - `QuickAddDrinkPreset.custom` and the widget's own request
    (`AppIntent.swift`): the Lock Screen button posts to the database
    without going through the app's request types.
- Decisions made, say so if they should differ:
  - The message "ABV can be at most 100 %." stays; typing 100 is accepted
    and saved as 99.99. The difference changes no BAC that anyone would
    see. Widening the column instead would be a migration; the app-side fix
    needs nothing from an owner.
  - A value above the limits (ABV 400, 33000 ml) is still refused with its
    message; it is not quietly turned into the maximum.
- Not changed: nothing in the database, and no migration.
- Tests: `DrinkAmountsTests` (rounding, the cap, and the JSON that is
  sent), two more in `DrinkDraftTests`, one more in
  `CustomQuickAddPresetTests`.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so the save itself was not tried against the database.
- Human check on a device:
  - "Add Drink" with volume 33.5 (or 33,5) and ABV 40: it is added, and the
    history shows 34 ml.
  - "Add Drink" with ABV 100: it is added.
  - Edit a drink to 0.5 ml: saved as 1 ml.
  - With "Use as widget custom button" on, add 33.5 ml, then tap the custom
    button on the Lock Screen: the drink is added.
- Backlog: B28 ticked.
