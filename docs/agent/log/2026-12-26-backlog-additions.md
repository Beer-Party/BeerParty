# 2026-12-26: three new backlog items

- Why: twelve `agent` pull requests were open when this run started
  (#191 to #202, none merged since 2026-12-23), so three could be
  opened before the limit of fifteen. Two pieces of work could be
  started: U25 (#203) and Q20 part 2 (#204). Everything else that is
  unticked on `main` waits for an owner (S2, S6, S7, S9, S14 step 2,
  S17, S19, U6, U14, B27, the swipe case of B43), for a migration file
  to be applied (S4, S11 step 1b, B5 step 4, B29, Q8 step 2, U19's app
  step), for one of those (Q12), or is in an open pull request (S20
  #191, B45 #192, B46 #193, Q2 part 28 #194, Q24 #195, Q23 #196, Q21
  #197, Q22 #198, U24 #199, U22 #200, Q20 part 1 #201, U23 #202). Q2
  part 29 (drinks) was not taken: #194 changes `LobbyView.swift` in
  sixteen places, among them the lines around the drink form and the
  drink requests. No `agent-queue` issue is open. The twelve open
  pull requests needed no repair: all green, no conflict, no comment.
- Read this time: `BACCalculator`, `BACBodyParameters`,
  `AuthViewModel`, the widget's `AppIntent.swift`,
  `LobbyLiveActivityService`, `LocationTrackingService`,
  `PreLobbyView`, `EmailSignIn` and `EmailSignInView`, the logic of
  `ProfileSetupView`, `ProfileInputLimits`, `MemberMapSection`,
  `MemberMapPins`, `MemberMapRows`, `LiveBACSection`, both
  `Info.plist` files and the usage texts in the project file.
- Added, each with the lines that show it and a way to fix it:
  - **B47**: on the Lock Screen nothing stops a second tap while the
    first drink is on its way (up to 18 seconds); each tap adds a
    drink. The app switches the same buttons off meanwhile.
  - **U26**: the answers of the Lock Screen buttons ("Added Beer.",
    "Couldn't add the drink...") are dialogs, which iOS most likely
    shows for Siri and Shortcuts only and not for a button on a Live
    Activity. Worded "most likely": it needs one tap on a locked
    phone. The fix shows the outcome in the activity itself.
  - **U27**: the hub is loaded when it appears and on pull-to-refresh
    only; coming back to the app the next day shows yesterday's lobby
    as "ACTIVE".
- Where they stand: B47 in front of B44, U26 and U27 in front of U20;
  not at the ends of the sections, and at least ten lines from every
  line an open pull request changes in `BACKLOG.md`. Owners: move them
  as you like. This branch was merged with all fourteen open branches
  (#203 and #204 included) in a scratch copy without conflict.
- Three, not five: the rest of what was read gave nothing sure enough.
  Looked at and not added:
  - A pin on the map carries the name only; how old the position is,
    is said to VoiceOver alone (`MemberMapPins.spokenAge`). A position
    is sent again every two minutes while sharing is on, so a pin that
    is shown is nearly always less than two minutes old; a number
    under every pin would say little.
  - The profile has no minimum age. Raised on 2026-11-18 and left to
    the owners (the legal drinking age differs by country); nothing
    new.
  - `AuthViewModel.loadInitialSession` still carries the comment "B6
    lives here" (noted on 2026-12-21).
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All three were found by reading; none was reproduced on
  a phone.
- What a human must do: read the three items; delete, reorder or tag
  them as you see fit. For U26, tap a drink button on a locked phone
  once and say whether a sentence appears. The agent starts B47 and
  U27 on a later run once they are on `main`, and U26 when one of you
  has said what the tap shows (or straight away, as written, if nobody
  says otherwise).
