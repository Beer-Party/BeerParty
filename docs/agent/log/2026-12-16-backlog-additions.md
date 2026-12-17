# 2026-12-16: five new backlog items

- Why: five backlog items could be started today (B41, Q15, Q2 part
  21, and the database parts of B40 and U19; pull requests #164 to
  #168). Everything else that is unticked waits for an owner (S2, S6,
  S7, S9, S14 step 2, U6, U14, B27), for a migration file to be applied
  (S4, S11 step 1b, B5 step 4, B29, Q8 step 2, U19's app step), for one
  of those (Q12), for an open pull request (B40's app part needs #162),
  or is in an open pull request (S15, S16, S17, B38, B39, B42). No
  `agent-queue` issue is open. So the sixth slot went to reading.
- How: the Lock Screen intents (`AppIntent.swift`),
  `LobbyLiveActivityService`, `QuickAddActivityPlan`,
  `LocationTrackingService` and the location functions of `LobbyView`,
  the hub (`PreLobbyView`), `AuthViewModel`, the join and create
  requests, `BACCalculator` and `BACBodyParameters` were read.
- Added, each with the lines that show it and a way to fix it:
  - **B43**: nothing reads a Live Activity's state. Buttons that iOS
    ended after eight hours are "updated" for ever and never replaced;
    buttons the user swiped away most likely come back by themselves.
    Worded "most likely": it follows from the code and Apple's
    documentation and was not tried on a phone.
  - **B44**: every position iOS delivers is uploaded as "here, now",
    whatever its accuracy and age.
  - **Q16**: the hub reads one row per member of every lobby the user
    was ever in, to show a count for the open ones.
  - **Q17**: the hub reads weight, age and gender in order to show the
    profile photo, and loses the photo when one of them is missing.
  - **Q18**: the Lock Screen context and the Live Activity are written
    every 30 seconds with nothing changed. To be done after B43 (same
    function).
- Where they stand: B43 and B44 at the end of "Bugs", Q16 to Q18 at
  the end of "Code health". Checked by merging this branch with all
  eleven other open agent branches in a scratch copy: no conflict.
- Not added, though looked at:
  - The BAC maths: the values are per mille and are labelled so
    everywhere; nothing wrong found.
  - `AuthViewModel.loadInitialSession` treats any failure to read the
    session as "signed out". Whether a start without a connection then
    shows the login screen depends on what the Supabase library does
    with a saved session it cannot renew; not certain enough from
    reading. #163 (B39) handles the same question for the hub; try a
    start in flight mode when checking it.
  - Joining a lobby again with its code resets the host's role to
    "guest" and empties the member's position until the next upload
    (noted on 2026-12-14 as well); S11 step 1b replaces that code.
- Verified: only `BACKLOG.md` and this file change; CI runs but builds
  nothing differently.
- What a human must do: read the five items; delete, reorder or tag
  them as you see fit. The agent starts them from the top on a later
  run once they are on `main`.
