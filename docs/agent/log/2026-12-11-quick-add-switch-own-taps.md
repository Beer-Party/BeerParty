# 2026-12-11: U18, the quick-add switch only reports the user's taps

- The bug: the "Lock Screen Quick Add" switch reported every change of
  its value (`onChange`), also when the lobby screen set it itself.
  Opening a lobby whose quick add was already on put the switch on,
  the switch reported "on", and the screen acted as if the user had
  tapped: "Widget quick add activated." at the bottom on every visit,
  and the sign-in fetched once more.
- Now the switch writes through its own binding
  (`QuickAddWidgetSection.tapBinding`), whose setter passes the new
  value on and then calls `onEnabledChange`. A switch only writes when
  it is tapped, so the lobby screen setting its own state is silent.
- What stays the same:
  - A tap on: the checks of B34 run (lobby open, Live Activities
    allowed, signed in); a refusal puts the switch back and says why.
  - A tap off: this lobby's buttons end, "Widget quick add
    deactivated."
  - A lobby opened with quick add on: the buttons are still refreshed,
    because the load ends with `syncLiveActivityContext()` anyway.
- One comment in `LobbyView.setQuickAddWidgetEnabled` said the switch
  also reports the screen's own changes; it now says the opposite. No
  other line of `LobbyView` changes.
- The same pattern is still in the two location switches of
  `MemberMapSection` (they report the screen's own setting at each
  load, which costs one save of unchanged values). Not touched here;
  see today's log for B36.
- Tests: `QuickAddSwitchTapTests` (four): a tap is passed on and
  reported; the screen's own setting, and putting the switch back
  after a refusal, are not.
- Verified: build and unit tests in CI. Not tried on a phone; the
  backlog item itself was found by reading ("most likely").
- Human check on a device:
  - Lobby with quick add on, go back to the hub, open the lobby again:
    no "Widget quick add activated." banner, the switch is on, the
    Lock Screen buttons still work.
  - Tap the switch off and on: the two banners appear as before.
  - Settings > BeerParty > Live Activities off, tap the switch on: it
    goes back and the message says where to allow them.
- Backlog: U18 ticked.
