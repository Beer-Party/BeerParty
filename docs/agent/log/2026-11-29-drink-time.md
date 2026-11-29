# 2026-11-29: U13, a drink that is logged late can be given its time

- Before: every drink was saved with the moment of the tap. Someone who
  logged the two beers of the last hour when they remembered to got both at
  the same minute: the BAC started too high, stayed too high for longer
  than it should, and the graph showed a jump that did not happen.
- Now: the "Add Drink" form has a "When" choice: Now, 15, 30, 45 min ago,
  1 hour ago. "Now" is the default and comes back after each added drink.
  The quick-add buttons (in the app and on the Lock Screen) stay "now".
- `DrinkTime` holds the rules, without UI:
  - the choices and their labels;
  - the time for a choice (nothing for "Now", so that case is exactly what
    it was);
  - the time that is really saved: never in the future, never more than an
    hour back, never before the lobby was made. The service applies it
    with the lobby's creation time, which it has already read to check that
    the lobby is open, so there is no extra request.
- The 15 minutes for editing and deleting count from the drink's time, so a
  drink placed 15 minutes back or more cannot be corrected once it is
  added. The backlog item names two ways out; this takes the one without a
  database change: with such a choice the form shows "A drink from 15
  minutes ago or earlier cannot be edited or deleted afterwards. Check it
  before adding." Counting from the moment of adding instead needs a new
  column and can follow as its own item if you want it.
- `LobbyBackendService.insertDrink` and the coordinator take an optional
  `consumedAt`; `DrinkDraft` carries `minutesAgo`; `AddDrinkSection` shows
  the picker and the note. After adding, this phone's BAC for the lobby is
  worked out for now, not for the drink's time.
- Things to know:
  - The other phones fetch new drinks by time, so a drink placed in the
    past reaches them with the full reload (every two minutes) instead of
    within 30 seconds. On the phone that added it, it shows at once.
  - Until B27's migration is applied, editing and deleting a drink do not
    work at all in the live database, whatever its time.
- Tests: `DrinkTimeTests`, one more in `DrinkDraftTests`.
- Verified: build and unit tests in CI. This workspace cannot run the app.
- Human check on a device:
  - "Add Drink": the "When" row is there and says "Now"; adding a drink
    works as before and the row is back on "Now" afterwards.
  - Choose "30 min ago" and add a drink: the note about editing shows
    before adding; the drink appears in "Drink History" with a time half an
    hour back; the graph rises at that time and the BAC is lower than for
    the same drink added as "Now".
  - In a lobby made five minutes ago, add a drink as "1 hour ago": it is
    saved at the lobby's creation time, and the graph looks sensible.
  - A second phone shows that drink within about two minutes.
  - The quick-add buttons still add a drink for now.
- Backlog: U13 ticked.
