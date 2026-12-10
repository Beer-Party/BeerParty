# 2026-12-09: B33, a friend's "Made it home" is no longer lost when you log a drink right after it

- Backlog item B33.
- The 30-second refresh asks for rows newer than a cursor. After the
  user's own "Add Drink" the cursor was set to that new drink. A "Made
  it home", "lobby closed" or "motion due" row that another phone wrote
  between this phone's last refresh and its own drink was then older
  than the cursor and never asked for. The two-minute full reload did
  fetch it, but threw system rows away without saying anything. So Ben,
  who logs a beer ten seconds after Anna's "Made it home", never saw
  her message.
- Two changes in `LobbyView`, both small:
  - `addDrink` leaves the cursor where it was
    (`DrinkListReload.cursorAfterOwnInsert`). The next refresh brings
    the own drink once more; `drinksNotShown` already drops it, so it
    is not counted twice.
  - `reloadAllDrinksIfNeeded` hands the system rows it fetched to
    `announceNewSystemNotices`. `LobbyEventFeed.merge` drops everything
    seen before, so nothing is said twice. This is the safety net for
    rows skipped for any other reason (a sending phone whose clock is
    behind, for example).
- Tests: four in `DrinkListReloadTests` (the cursor stays; a drink
  placed in the past does not move it back; without a cursor the drink
  becomes one; the own drink coming back is not added twice) and two in
  `LobbyEventFeedTests` (a full reload announces only the missed row;
  with nothing missed it says nothing).
- Verified: build and unit tests in CI.
- Human check on a device (two phones, one lobby, both on the lobby
  screen): on phone A tap "Made it home"; within about ten seconds add
  a drink on phone B. Within half a minute B shows "... is safely at
  the fortress of dreams." B's drink appears once in the history and
  B's BAC counts it once.
- Backlog: B33 ticked.
