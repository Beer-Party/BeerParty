# 2026-12-11: B36, a failed request no longer switches location sharing off

- The bug: the lobby screen asks for the user's location sharing setting
  at every load, also on pull-to-refresh. `fetchLocationSharingSettings`
  answered any failure with "foreground off, background off", and the
  screen took that as the user's setting: both switches went off,
  tracking stopped and the member's stored position was cleared. Nothing
  was said. A pull-to-refresh with a weak signal ended the sharing of
  someone walking home.
- Found while fixing it, and worse than the backlog item says: the two
  switches report every change of their value, also the screen's own
  (`MemberMapSection`, `onChange`). So the wrong "off" was then also
  **saved to the profile** whenever that second request got through. The
  member stayed off the map in every lobby until they noticed.
- Now `fetchLocationSharingSettings` throws when the profile cannot be
  read, and `LocationSettingsLoad.step` (new, tested) says what a load
  means:
  - it worked: use the settings;
  - it failed, and the settings are already known on this screen: keep
    the switches and the tracking as they are, say nothing;
  - it failed on the very first load: the switches stay as shown (off),
    tracking is not touched, the stored position is left alone, and the
    status line says "Couldn't load your location setting. Pull down to
    try again." (not in a lobby whose live updates have ended).
- "Known" also means: the user set a switch by hand on this screen and
  the save worked.
- One limit, left as it is: after a failed first load, a tap on one
  switch saves both as they are shown, so background sharing is saved
  as off even if it was on before. The message asks for a pull-down
  first; sending only the changed switch would be a separate change.
- Not changed: the switches still report the screen's own changes as if
  tapped (one extra save of the same values at each load, and it resets
  the "paused since you made it home" state when the value changes).
  U18 is the same pattern for the quick-add switch; worth a backlog item
  for these two switches once U18's fix has been seen to work.
- Tests: `LocationSettingsLoadTests` (six).
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - Lobby open, sharing on, pin on the map. Flight mode on, pull to
    refresh: both switches stay on. Flight mode off: the pin is still
    there (or back within 20 seconds), and "Edit Profile" still shows
    sharing on.
  - Flight mode on, open a lobby from the hub: the lobby does not load
    at all then, so the "Couldn't load your location setting" line is
    hard to reach by hand; it needs the profile request alone to fail.
  - Normal use: switching sharing on and off still starts and stops the
    pin, and "Made it home" still pauses sharing.
- Backlog: B36 ticked.
