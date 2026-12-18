# 2026-12-17: Q17, the hub asks for the photo's path alone

- Before: `PreLobbyView.loadProfileSummary` asked for
  `id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background`
  with `.single()`, decoded a whole `UserProfile` and used the photo's
  path alone. The body values came to the phone at every appearance
  of the hub for nothing, and a row with one of those columns empty
  failed to decode and took the photo away.
- Now: it asks for `profile_pic_path` only, as a list with
  `limit(1)`, decoded into `HubProfilePhotoRow`
  (`Features/Lobby/HubProfilePhoto.swift`). `HubProfilePhoto.path(in:)`
  gives the path, or nil for no row, no photo or an empty path.
- One thing changes besides: a request that failed no longer removes
  the photo that is on screen. Before, "failed" and "no row" were the
  same error and both showed the grey placeholder; now the list makes
  them different, and a failure says nothing about the photo. The
  list of lobbies has behaved that way since B39. With a complete row
  and a working connection nothing changes.
- The lobby's own `ProfilePhotoRow` (other members' photos, keyed by
  user) is left as it is; it needs the id.
- Six new tests in `HubProfilePhotoTests`: the columns asked for; a
  row with only that column; null and a missing key; an empty path;
  no row; other columns, also empty ones, do not matter.
- `PreLobbyView.swift`: only the body of `loadProfileSummary`
  changes. Today's Q16 changes `loadMemberLobbies`, the function
  above it, about 30 lines away; both branches were merged together
  in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone; the
  request itself needs the database.
- Human check on a phone:
  - The hub shows your photo top left and in the bar, as before.
  - "Edit Profile", choose another photo, save: the hub shows the new
    one.
  - Flight mode, pull down to refresh: the photo stays (it may still
    turn grey if iOS has to load the picture itself again).
- Backlog: Q17 ticked.
