# 2026-12-14: Q2 part 20, correcting a drink leaves LobbyView

- What is left of Q2 is the state of the lobby screen and its loading
  code, one group per run (see the logs of parts 17 to 19). The groups
  named as next all wait for an open pull request that changes the same
  lines: the rest of the motions for #154, location for #142, quick add
  for #145. Today's is a group from "drinks" that none of them touches:
  the "Edit Drink" sheet and the deleting of a drink.
- Before: four properties in `LobbyView` (`editingDrink`, `editDraft`,
  `isSavingDrinkEdit`, `drinkMutationInFlightID`) and, in
  `saveDrinkEdit` and `deleteDrink`, the checks with their sentences in
  front of the request.
- Now: one value, `DrinkCorrection`
  (`Features/Lobby/DrinkCorrection.swift`), made like
  `TwoTapConfirmation` and `InviteCodeReveal`: no UI, no network.
  `begin` opens the sheet filled in with the drink; `save` answers a
  tap on "Save" with "refused, say this", "the form is not a drink" or
  "send these values"; the lobby screen sends them and reports back
  with `saved` and `finishSaving`. Deleting has `beginDeleting` and
  `finishDeleting`. `isBusy` is what keeps the two-minute reload from
  replacing the list while a change is on its way.
- Nothing a user sees changes: same sentences, the sheet closes after
  a saved edit and stays open with what was typed after a failed one,
  "Saving..." stays until the BAC has been sent, and the two buttons of
  the drink being deleted are greyed out. `DrinkEditSheet` and
  `DrinkHistorySection` are untouched (the open pull request #149
  changes colours in both).
- Eleven new tests in `DrinkCorrectionTests`: nothing open or busy at
  first; "Edit" fills the sheet in; a second "Edit" does not keep the
  first one's words; "Save" sends the name trimmed and the amounts as
  they are stored; after the 15 minutes "Save" closes the sheet with
  its sentence; a form without a number does nothing; a saved edit
  closes the sheet and stays busy until finished; a failed one keeps
  sheet and words; closing the sheet does not end a save on its way;
  "Delete" marks the drink until finished; a late "Delete" is refused.
- Open pull requests that change `LobbyView.swift` (#142, #145, #152,
  #154) were merged together with this branch in a scratch copy: no
  conflict, so the five can be merged in any order.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - Add a drink, open "Drink History", tap "Edit": the sheet shows the
    drink's name, volume and ABV. Change the name, "Save": "Saving..."
    for a moment, the sheet closes, "Updated ..." is shown and the
    list has the new name.
  - "Edit", change something, swipe the sheet down, "Edit" again: the
    drink's saved values are shown, not what was typed before.
  - Flight mode, "Edit", "Save": an error line; the sheet stays open
    with what was typed.
  - "Delete" on a drink: its two buttons are greyed out for a moment,
    then "Deleted ..." and the drink is gone. (Until the migration of
    B27 is applied, "Edit" and "Delete" most likely answer that the 15
    minutes are over; that is B27, not this change.)
- Backlog: `BACKLOG.md` is not changed in this pull request, for the
  reason given in the log of part 19: the line belongs right after
  "Part 18", which the open pull request #152 adds at the same place.
  A run after #152 is merged adds, after the line for part 19:
  "Part 20, 2026-12-14: the "Edit Drink" sheet's state and the drink
  being deleted moved to `DrinkCorrection`, with unit tests; four
  `@State` properties became one." Q2 itself stays open.
- Next for Q2: the rest of the motions group once #154 is merged
  (`motions`, `isRefreshingMotions`, `motionVoteInFlightID`,
  `castMotionVote` to `resolveAndNotifyMotionsIfNeeded`), location
  once #142 is, quick add once #145 is.
