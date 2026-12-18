# 2026-12-17: B44, only a good position goes on the map

- Before: `LocationTrackingService` handed every position iOS
  delivered to the lobby screen, which uploaded it with the time of
  the upload. Nothing looked at the position's own accuracy or age.
  The first position after sharing is switched on is often one iOS
  had kept from earlier, and indoors a position can be several
  hundred metres off; every member then saw the pin in the wrong
  place with a fresh time, and the re-send kept sending it.
- Now: `PositionQuality.mayBeShared` (`Core/Services`) is asked in
  `didUpdateLocations` before `lastLocation` is set and before the
  lobby screen is told. A position is shared when its circle of
  uncertainty is valid (0 or more) and at most 150 metres, and when
  it is at most two minutes old as iOS hands it over. Of several
  positions delivered at once the newest good one is taken. A
  refused position changes nothing: the last good one stays for the
  re-send.
- The two limits are named constants
  (`PositionQuality.maxUncertaintyMeters`, `PositionQuality.maxAge`)
  for the owners to change.
- What this costs: a phone that only gets coarse positions has no pin
  instead of a wrong one. That is the case indoors without Wi-Fi for
  a while, and always when "Precise Location" is switched off for the
  app in iOS Settings (circles of several kilometres). The screen
  does not say so yet; the hint under the switch only knows "no
  permission". Worth a backlog item on a later run: when
  `accuracyAuthorization` is `.reducedAccuracy`, show a line such as
  "Precise Location is off for Beer Party, so your position is not
  shown."
- The re-send is not touched: a member who sits still is still sent
  again every two minutes with the last good position, whatever its
  age (that is what the re-send is for).
- Eight new tests in `PositionQualityTests`: exact and fresh is
  shared; not valid, too wide, too old and both are not; the two
  limits themselves still pass; a time slightly ahead of the clock is
  not old.
- `LocationTrackingService.swift` is changed by no other pull request
  of today.
- Verified: build and unit tests in CI. Not tried on a phone; the
  delegate call itself is not covered by a unit test.
- Human check on a phone, two members in one lobby:
  - Switch "Share my location" on outdoors: the pin appears within a
    few seconds, at the right place.
  - Indoors, away from windows: the pin may take longer to appear or
    to move; it should not jump streets away. If members often have
    no pin, raise `maxUncertaintyMeters`.
  - With "Precise Location" off for the app in iOS Settings: no pin
    (expected for now, see above).
- Backlog: B44 ticked.
