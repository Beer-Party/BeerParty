# 2026-12-01: five new backlog items

- Why: this run had five things to do (three steps of issue #71, one of
  issue #70, Q2 part 12) and the backlog had nothing else to take. What is
  unchecked on `main` is tagged `needs-owner`, waits for an owner to apply
  a database file (S11 step 1b, B27), waits for an app version to reach
  the phones (B5 step 4), has a pull request open (S4 step 2 in #90), or
  is large (Q8). Yesterday's five items (#95) are not merged yet. The
  run's instructions say to read the code and add up to five concrete
  items in that case, in a pull request of their own.
- Only `docs/agent/BACKLOG.md` and this file change. No code.
- Added, each with where it is in the code and a proposed fix:
  - S13: no privacy manifest (`PrivacyInfo.xcprivacy`) for the app and the
    widget, which App Store Connect asks for because both use
    `UserDefaults`.
  - B30: location updates are allowed to pause themselves and are never
    started again, so a member who sat still probably stops being shared.
  - Q13: the database's timestamps are parsed in five places.
  - U15: the iPhone app rotates to landscape, where the lobby screen's
    pinned buttons cover much of the form.
  - U16: VoiceOver reads the quick-add buttons as "beer mug", "droplet"
    and so on, with no word of what a tap does.
- Where they stand in the file: each is placed one item above the end of
  its section, not at the end. #95 adds its items at the end of the same
  sections, and two pull requests that add lines at the same spot collide.
  This way #95 and this one merge in either order (checked with a trial
  merge, also against #90 and #94, which edit the backlog too). The numbers
  continue after #95's (S12, B29, Q11, Q12, U14). Reorder as you like.
- How they were found: reading `LocationTrackingService.swift`,
  `LockScreenQuickAdd.swift`, `LobbyLiveActivityService.swift`, the
  widget's `AppIntent.swift` and `BeerPartyWidgetLiveActivity.swift`,
  `PreLobbyView.swift`, `RootView.swift`, the logic half of
  `LobbyView.swift`, and the build settings in `project.pbxproj`. No
  database was read today.
- Looked at and not added:
  - The Lock Screen buttons stop working when the phone has been locked
    for over an hour. Known since B4; it needs your decision on storing
    the long-lived sign-in for the widget (log of 2026-11-14).
  - `RootView`'s "Couldn't load your profile" screen still has a system
    blue button; that is a step of issue #71, not a backlog item.
- B30 is worded "probably": whether and when iOS pauses the updates can
  only be seen on a phone over an evening.
- Verified: the facts in each item were checked against the code on
  `main`. CI only confirms that nothing else changed.
- Human must do: read the five items; reorder, reword or delete them.
  S13 asks an owner to compare a list with App Store Connect when it is
  done. Nothing else.
