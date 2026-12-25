# 2026-12-25: Q22, two reads of the lobby screen ask only for what they use

- Before (1): `fetchLocationSharingSettings`, sent at every load and
  every pull-to-refresh of a lobby, asked for
  `id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background`
  and decoded a whole `UserProfile` to read two switches. It used
  `.single()`, which fails in the same way for "no row" and for "no
  connection".
- Now (1): it asks for the two switch columns, as a list with
  `limit(1)`, decoded into `LocationSharingRow`.
  `LocationSharingRead.settings(in:)` turns the answer into
  `LocationSharingSettings`.
- Before (2): `fetchLobbyMemberIDs`, sent every 30 seconds, asked for
  `user_id,nickname` and used the ids. Now it asks for `user_id`.
- Behaviour: the same for every user who has a profile row, which is
  everyone who can reach a lobby (profile setup comes first). The one
  difference: should the row be missing, the answer is "both switches
  off" and no longer a failed request (which showed "Couldn't load
  your location setting" or kept the earlier switches). A switch
  column that is empty counts as off; the table does not allow that
  today (`not null default false`).
- Eight new tests in `LocationSharingReadTests`: the columns, both
  switches, no row, an empty switch, a missing column, extra columns,
  and that an empty answer is an answer for `LocationSettingsLoad`.
- `LobbyBackendService.swift`: only these two functions change. The
  branch `agent/2026-12-25-map-positions-only` (Q21) changes
  `fetchMemberLocations`, sixty lines further down; both were merged
  together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone:
  - Open a lobby with "Share my location" on: the switch is on and
    the pin appears, as before.
  - Switch it off, leave the lobby screen and open it again: the
    switch is off.
  - With two phones: a member who joins appears in the lists within
    about 30 seconds, as before.
- Backlog: Q22 ticked.
