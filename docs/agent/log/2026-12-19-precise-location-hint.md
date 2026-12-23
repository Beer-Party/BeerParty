# 2026-12-19: U21, the map says when "Precise Location" is off

- #171 (B44) is merged, so this could start.
- Before: with "Precise Location" switched off for the app in the
  iPhone's Settings, iOS only gives positions that are kilometres
  wide. Since B44 none of those is shared, so the switch "Share my
  location in foreground" said on, no pin appeared on any phone, and
  nothing said why.
- Now: under the two switches, in that case: "Precise Location is off
  for BeerParty, so your position is not shown. Switch it on in the
  Settings app (BeerParty > Location)."
- How: `LocationTrackingService` publishes `accuracyAuthorization`
  next to `authorizationStatus` (read at start and in the same
  delegate call, which iOS also makes when that switch changes).
  `LocationTrackingPlan.needsPreciseHint(wantsTracking:status:accuracy:)`
  is true when sharing is on, location is allowed and the accuracy is
  reduced; `MemberMapSection` shows `LocationTrackingPlan.preciseHint`.
  It never appears together with the "Location access is off" line.
- Not changed: what is shared (B44's 150 metres), and no question to
  iOS for a one-time exact position; that needs a purpose text in
  `Info.plist` and is a decision for the owners.
- Five new tests in `LocationTrackingPlanTests`.
- `LobbyView.swift`: one new argument where `MemberMapSection` is
  made. All of today's branches were merged together in a scratch
  copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone:
  - Settings > BeerParty > Location: switch "Precise Location" off.
    In a lobby, switch sharing on: the new line appears under the
    switches, and no pin of yours on a second phone.
  - Switch "Precise Location" on again and come back to the app: the
    line goes and the pin appears within a minute.
  - With location access set to "Never": only the old line shows.
- Backlog: U21 ticked.
