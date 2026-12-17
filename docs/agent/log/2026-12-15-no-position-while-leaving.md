# 2026-12-15: S16, no position is written while a member leaves

- The bug: "Leave Lobby" sent its four deletes while location sharing
  was still running; sharing stopped only when the screen went away. A
  position that came in those seconds was uploaded as an upsert, which
  made the `member_state` row again after it had been deleted: a
  position, under the name "Member", in a lobby the user had left.
- Now `leaveLobby` in `LobbyView` sets `isLeavingLobby` and stops the
  location updates before the first delete. While it is set:
  - no position is uploaded, neither a new one nor the two-minute
    re-send ("may a position be uploaded" is one function now,
    `OwnLocationUpload.isAllowed`, used at both places);
  - `refreshLocationTrackingState` does not start tracking again (a
    load that ends in those seconds could have);
  - the BAC write is skipped too. It is an upsert into the same row
    and would have left an empty row behind in the same way.
- When leaving fails, the flag is taken back and sharing starts again
  as the switches say.
- What is left: an upload that is already on its way at the moment of
  the tap cannot be called back. The window was seconds before; it is
  one request now.
- "Delete Lobby" is unchanged: all rows go with the lobby, and a late
  upload is refused because the lobby is gone.
- Tests: `OwnLocationUploadTests` (seven): uploads in a live lobby
  with sharing on; not while leaving; not with the switch off, after
  sharing ended, after "Made it home", or once the lobby is over;
  again after leaving failed.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device (a guest in a lobby, "Share my location"
  on; "Leave Lobby" only really deletes once the migration of B27 is
  applied):
  - "Leave Lobby", two taps: the screen closes as before. On another
    member's phone the leaver's pin is gone at the next refresh and no
    pin named "Member" appears.
  - Flight mode, "Leave Lobby", two taps: "Couldn't leave the lobby"
    is shown. Flight mode off: your pin is on the map again within a
    couple of minutes, without touching the switch.
- Backlog: S16 ticked.
