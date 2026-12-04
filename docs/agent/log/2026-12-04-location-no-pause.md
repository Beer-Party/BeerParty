# 2026-12-04: B30, location sharing no longer lets iOS pause it

- Backlog item B30. `LocationTrackingService` allowed iOS to pause location
  updates when the phone has not moved for a while (a table in a bar). By
  Apple's documentation iOS does not start them again by itself, and
  nothing in the app did. With the app in the background that would be the
  end of sharing for the night; the walk home would never be shown.
- The change: `pausesLocationUpdatesAutomatically = false`. The 25-metre
  filter stays, so a phone that lies still still produces no updates and
  no uploads of its own.
- Battery: with background sharing on, the phone's location hardware now
  stays on for as long as sharing is on, also at the table. That is the
  price of the walk home being shown. Sharing still ends by itself five
  hours after the lobby closes and after "Made it home".
- Not done, on purpose: the item also proposed that the two-minute re-send
  (B16) stop repeating a position older than 15 minutes. Without the pause
  that would be wrong. iOS sends a new position only after 25 metres, so
  for someone who sits for an hour the last position is an hour old and
  still right; a 15-minute limit would take them off the map again, which
  is the bug B16 fixed. The stale pin the item feared came from the pause,
  and the pause is gone.
- Done instead, for the one case where the last position really is stale:
  the user takes the location permission away in Settings while sharing
  is on. Updates stop, but the service kept the last position and the
  re-send went on uploading it every two minutes with a fresh time, for
  as long as the lobby screen was open. Now the service forgets the
  position when permission is gone, and `LocationResend.isDue` takes
  "is location allowed" and says no without it.
- Tests: `LocationResendTests` has one new test (nothing is sent once
  access is taken away); the others pass the new argument.
- Verified: build and unit tests in CI. Whether iOS paused the updates
  before, and that it no longer does, can only be seen on a phone over an
  evening. This is still "probably", as the item said.
- Human check on a device:
  - Two phones in one lobby, background sharing on, on one of them. Leave
    that phone lying still for 30 to 40 minutes with the app in the
    background, then walk a few hundred metres. On the other phone the
    pin should move along. (Before, it would probably have stayed or
    vanished.)
  - Watch the battery of the sharing phone over an evening and say so if
    it is too much; the alternative is to let iOS pause and restart the
    updates ourselves, which is more code.
  - With sharing on and the lobby screen open: Settings > BeerParty >
    Location > Never, back to the app. The hint about Settings appears and
    your pin disappears from the other phone within about five minutes.
- Backlog: B30 ticked; device check still open.
