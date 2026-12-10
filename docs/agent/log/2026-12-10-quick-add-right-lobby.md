# 2026-12-10: B34, Lock Screen quick add tells the truth and keeps to its lobby

- Backlog item B34. Three faults in one place:
  1. With Live Activities switched off for BeerParty in Settings, the
     "Lock Screen Quick Add" switch went on, the app said "Widget quick
     add activated." and the Lock Screen stayed empty.
  2. An activity that was started in lobby A was reused when quick add
     was switched on in lobby B. Its name cannot change, so the Lock
     Screen said "A" while the buttons added drinks to B.
  3. Closing, leaving or deleting lobby A (and seeing it close) ended
     the Lock Screen buttons even when they were B's.
- The fix:
  1. The lobby screen asks first whether Live Activities are allowed
     (`LobbyLiveActivityService.areActivitiesAllowed`). If not, the
     switch goes back and the status line says: "Live Activities are
     switched off for BeerParty, so nothing can be shown on the Lock
     Screen. Allow them in the Settings app under BeerParty, then switch
     this on again."
  2. `QuickAddActivityPlan.plan` (new, no UI) decides for the running
     activities: the lobby's own one is brought up to date, every other
     one is ended, and a new one is started when none is left.
     `LobbyLiveActivityService.upsertActivity` carries that out.
  3. New `endContext(ofLobby:)`, used by "Closing Time", "Leave Lobby",
     "Delete Lobby", a lobby seen closing and a lobby found deleted: it
     ends the buttons only when the saved context is this lobby's (or
     there is none). Signing out still ends everything.
- One more thing found on the way and fixed with it: the switch reports
  every change, also when the screen itself puts it back after a
  refusal. That second report ran the "switched off" path, which ended
  whatever buttons existed and replaced the refusal ("This lobby is
  closed...", "Please sign in again") with "Widget quick add
  deactivated." Now a switch-off only acts when the buttons are this
  lobby's, and the refusals clear this lobby's buttons themselves, so
  their own sentence stays on screen.
- Not covered: starting the activity can still fail for another reason
  (the system's limit on activities); that is still silent (`try?`).
  Telling the user would mean waiting for the start before the message,
  a larger change.
- New tests in `QuickAddActivityPlanTests` (ten): nothing is planned
  when activities are off; start, reuse, replace; only the other
  lobby's activity ends when both run; a double is ended; capitals in
  the stored id do not matter; a lobby may end only its own buttons.
- Verified: build and unit tests in CI. CI cannot show the Lock Screen
  and has no Settings switch, so none of the three was seen working.
- Human check on a device:
  - Settings > BeerParty > Live Activities off. In an open lobby switch
    "Lock Screen Quick Add" on: the switch goes back and the message
    above appears. Allow them again, switch on: the buttons appear.
  - Two open lobbies A and B. Switch quick add on in A, then in B: the
    Lock Screen shows B's name, and a tap adds the drink to B.
  - With B's buttons on the Lock Screen, open A and leave it (or close
    it as host): B's buttons are still there and still work.
  - In B, switch quick add off: the buttons go and the line says
    "Widget quick add deactivated."
- Backlog: B34 ticked.
