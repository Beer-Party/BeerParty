# 2026-12-26: U25, the small Dynamic Island shows pictures, not buttons

- Before: while the phone is in use, the small ("compact") Dynamic
  Island showed a beer on the left and a drop of water on the right,
  each written as a `Button(intent: QuickAddDrinkIntent(...))` like
  the buttons on the Lock Screen. As far as Apple's documentation
  says, iOS runs the buttons of a Live Activity on the Lock Screen and
  in the expanded island only; a tap on the small island opens the
  app, whatever was tapped. A user who tapped the beer landed in the
  app and no drink was logged.
- Now (`BeerPartyWidgetLiveActivity`, `compactLeading` and
  `compactTrailing`): the left side is the mug of the `minimal` form.
  The right side is a raised hand while a motion waits for this
  member's vote (the same condition as for "Aye" and "Neigh":
  `shouldShowMotionVote` and a destination), and empty otherwise.
  VoiceOver reads "BeerParty lobby" and "A motion is open for voting".
- The Lock Screen and the expanded island (long press) keep all their
  buttons; nothing there changed.
- The decision made without an owner: the backlog item says "fix, if
  the tap opens the app" and asks an owner to try it once. This run
  went by Apple's documentation and made the fix. If a phone shows
  that the two small buttons did add a drink, close this pull request
  unmerged; nothing else depends on it.
- No test: view code only, and the widget has no test target. The
  build of the widget in CI is the check.
- The Q23 pull request (#196) changes `motionVoteButton` and
  `quickButton` further down in the same file (from line 128); these
  lines (104 to 107) are not next to them, and the two were merged in
  a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone with a Dynamic Island (iPhone 14 Pro or
  later):
  - Switch quick add on in a lobby and go to the Home Screen: a mug on
    the left of the island, nothing on the right.
  - Tap the island: the app opens. Long press: the expanded island
    with the drink buttons; a tap on one adds a drink.
  - With an open motion you have not voted on: a raised hand on the
    right; after voting it goes.
- Backlog: U25 ticked.
