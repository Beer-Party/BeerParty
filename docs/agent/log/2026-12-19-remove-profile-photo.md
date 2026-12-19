# 2026-12-19: S18, a saved profile picture can be taken down

- Before: the profile screen could replace the saved picture but not
  remove it, and the save could not have removed it either: an empty
  `profilePicPath` is left out of the request by `UserProfile`'s
  encoding, so the database kept the column. The picture stayed on
  every member's "Live BAC" list and map, and fetchable by its link
  (the bucket is public, S9), until another one took its place.
- Now: with a saved picture and no new one chosen, "Remove my
  picture" stands under the avatar. A tap shows the placeholder and
  "Your picture is removed when you tap Save Profile.", with "Keep my
  current picture" as the way back. "Save Profile" then writes
  `profile_pic_path` as an explicit null and deletes the file
  afterwards (`removeProfileImage`, best effort, as for a replaced
  picture). Choosing another picture after the tap replaces the saved
  one as before.
- How: `ProfilePhotoChoice.savedPhotoLine` and `removesSavedPhoto`
  (what the line says, whether the save removes),
  `ProfilePhotoPath.removedPath` (which file goes; only one in the
  user's own folder), and `ProfileSaveRequest`, the row as the save
  sends it: the same keys as `UserProfile`, with the path as null
  when a removal is asked for. A save without a removal sends exactly
  what it sent before (there is a test for that).
- Not known from the repo: whether the bucket's rules let a user
  delete the own file (S9). If they do not, the profile no longer
  points at the picture and no screen shows it, but the file stays
  fetchable by its old link. An owner can see this in Supabase:
  Storage > `profile_pics` > the user's folder after a removal.
- Not changed: the database (the column was already allowed to be
  empty), the hub and the lobby (they draw the placeholder for an
  empty path already).
- Thirteen new tests in `ProfilePhotoPathTests`, among them that the
  request really carries the null.
- Only `ProfileSetupView.swift`, `ProfilePhotoChoice.swift`,
  `ProfilePhotoPath.swift` and the tests change; none of today's
  other branches touches them.
- Verified: build and unit tests in CI. Not tried on a phone, and the
  request was not sent to a database.
- Human check on a phone with a saved picture:
  - Edit Profile: "Remove my picture" is under the avatar. Tap it:
    placeholder, the note, "Keep my current picture". Tap that: the
    picture is back.
  - Tap "Remove my picture", then "Save Profile": the hub shows the
    placeholder; a second phone in the same lobby shows it within two
    minutes.
  - Open Edit Profile again: no picture, "Tap to add a picture".
  - In Supabase, Storage > `profile_pics`: the file is gone. If it is
    still there, the bucket has no delete rule for the owner; say so
    in S9.
  - Remove, then choose a new photo before saving: the new one is
    saved.
- Backlog: S18 ticked.
