# 2026-12-17: B43, first step: Lock Screen buttons that iOS ended are replaced

- Before: `LobbyLiveActivityService.upsertActivity` took every entry
  of `Activity.activities` as running. iOS ends a Live Activity after
  eight hours and goes on listing it (and showing it, frozen, for up
  to four more). Such an activity of this lobby was "brought up to
  date", which does nothing, and no new one was started: the switch
  said "on", the buttons were dead or gone, and switching off and on
  did not help while the old one was listed.
- Now: `QuickAddActivityPlan.plan` gets each listed activity with a
  state of the plan's own (`ListedState`: `live`, `ended`,
  `dismissed`); the service translates `activityState` (active, stale
  and pending are `live`). Only a live activity of this lobby is
  brought up to date. One that is over is ended for good
  (`dismissalPolicy: .immediate`, as the other cases already were)
  and, with none live, a new one is started.
- So while the switch is on and the lobby screen is open, buttons
  that ran out after eight hours are replaced at the next write
  (within 30 seconds), and at once when the lobby is opened again.
- The third case of the item is NOT done: buttons the user swiped
  away. The item asks to try on a phone first what
  `Activity.activities` lists after a swipe; that cannot be done from
  here. What happens now in the two possible cases:
  - If iOS no longer lists the swiped activity: as before, a new one
    is started at the next write, so the buttons come back within 30
    seconds while the lobby screen is open.
  - If iOS lists it as `dismissed`: before this change nothing came
    back; now a new one is started as well.
  Either way the rule today is "switch on means buttons shown"; to
  remove them, use the switch. `dismissed` cannot simply be read as
  "the user switched it off": iOS reports the same state when it
  removes an ended activity itself, and for a moment after the app
  ended one (switching the switch off and on quickly), so the switch
  would turn itself off in those cases.
- What an owner would have to try, on a phone with the debugger or a
  log line: switch "Widget quick add" on, swipe the buttons off the
  Lock Screen, open the app and see whether
  `Activity<LobbyQuickAddActivityAttributes>.activities` still holds
  the activity and with which `activityState`. With that known, the
  second step ("swiped away means switched off, with a line saying
  so") can be written. B43 is tagged `needs-owner` for it.
- Q18 named B43 as coming first because both change `updateContext` /
  `upsertActivity`. This step is the change to that function, so Q18
  can be taken once this is merged.
- Tests in `QuickAddActivityPlanTests`: the nine existing plan tests
  now pass live activities; five new ones: an ended one is taken away
  and a new one started; a dismissed one is not brought up to date; a
  live one is kept next to an ended one of the same lobby, in either
  order; another lobby's ended one goes too; with Live Activities
  switched off nothing is ended.
- `LobbyView.swift` is not changed.
- Verified: build and unit tests in CI. Not tried on a phone, and
  ActivityKit itself is not covered by unit tests.
- Human check on a phone (takes a long evening, or a debugger):
  - Switch "Widget quick add" on: buttons appear; beer, wine, shot and
    water still add a drink from the Lock Screen.
  - Switch it off and on again a few times quickly: exactly one set of
    buttons is on the Lock Screen at the end.
  - Leave it on for more than eight hours with the lobby still open
    (or end the activity from Xcode), then open the lobby: the old,
    frozen buttons go and working ones appear.
- Backlog: B43 stays unticked, now `needs-owner`, with what is done
  and what is left in its first lines.
