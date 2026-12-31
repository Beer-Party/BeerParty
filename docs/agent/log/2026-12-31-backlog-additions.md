# 2026-12-31: five new backlog items

- Why: six `agent` pull requests from 2026-12-30 were open and
  unmerged when this run started (#206 to #211), all green, none with a
  conflict or a review comment, so nothing needed repair. One piece of
  work could be started beside them: Q20 part 5 (#212). Everything
  else that is unticked waits for an owner (S2, S6, S7, S9, S14 step
  2, S17, S19, U6, U14, B27, B43, B45, B46), for a migration file to be
  applied (S4, S11 step 1b, B5 step 4, B29, Q8 step 2, U19's app step),
  for one of those (Q12, S20 step 3), or would change lines an open
  pull request changes: the last part of Q2 (the load sets the drink
  list that #209 moves), Q20 part 4 (the drink reads sit between the
  lines #208 removes) and U26 (the lines of `QuickAddDrinkIntent` that
  #206 changes). B48, Q25 and U28 exist only in #211 and are not on
  `main` yet. No `agent-queue` issue was open.
- Read this time: `AuthViewModel`, `BeerPartyApp`, `LoginView`,
  `EmailSignInView`, `ProfileSetupView`, `ProfileImageService`,
  `MakeLobbyView`, `BACCalculator`, `BACBodyParameters`, `BACUnit`,
  `BuddyComparison`, `MotionTally`, `MotionProposal`, the motion, drink
  history, live BAC, buddy and map sections, `LocationTrackingService`,
  `LobbyLocationSharing`, `LobbyPolling`, the Live Activity view and
  service, and `close_expired_motions` in the migration of 2026-11-12.
- Added, each with the lines that show it and a way to fix it:
  - **U29**: the number of ayes a motion needs is shown nowhere, and
    members who have gone home count against it (4 of 4 present in a
    lobby of 6 does not pass). Step 1 is app only; the rule itself is
    for the owners.
  - **U30**: a drink's volume is millilitres only; fluid ounces for
    phones set to the United States.
  - **U31**: numbers are written with a point in some places and with
    the region's comma in others, on the same screen.
  - **U32** (`needs-owner`): the buddy comparison says "behind" and
    "standard beers behind"; a wording question, with Apple's review
    guideline on encouraging excessive drinking in mind.
  - **U33**: a sign-in link that fails says nothing, and every
    `beerparty://` link is handed to sign-in.
- Where they stand: all five at the end of section 4, which is the end
  of the file, more than fifty lines from every line the open pull
  requests change in `BACKLOG.md`. This branch was merged with all
  seven of them (#206 to #212) in a scratch copy without conflict.
  Owners: move them as you like.
- Looked at and not added, because not sure enough or too small: the
  photo upload falls back to the old file name after any failure, not
  only a refused one; switching the weight unit there and back turns
  75.0 kg into 74.8; an invite code typed by the host has no upper
  length; joining again writes the role "guest" over the host's
  "admin" (nothing reads the role, and `join_lobby` of S11 keeps it).
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All five were found by reading; none was reproduced on
  a phone. For U31, that `Text` with `specifier:` follows the region
  is from Apple's documentation.
- What a human must do: read the five items; delete, reorder or tag
  them as you see fit. U32 needs a decision; U29 step 2 and U33 ask
  one question each.
