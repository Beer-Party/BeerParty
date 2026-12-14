# 2026-12-11: B35, "Edit Profile" that failed to load can no longer be saved

- The bug: when "Edit Profile" could not fetch the saved profile, it said
  "Could not load profile. You can still create one now." and left the
  form empty. Typing weight and age again and saving then wrote that
  empty form over the profile: the photo gone, both location switches
  off, gender back to the first option.
- Now the screen remembers whether the form was filled from the saved
  profile (`ProfileFormLoad`: loading, loaded, failed). The rule is one
  small function, `ProfileFormSave.maySave`: first-time setup may always
  save; "Edit Profile" only after the load worked.
- When the load failed on "Edit Profile":
  - "Save Profile" is off (and `saveProfile` checks once more itself).
  - A pane says "Couldn't load your profile, so it can't be changed
    right now. Check your connection and try again." with a "Try again"
    button that runs the same load again. It is its own pane, not the
    usual message line, so choosing a photo (which empties that line)
    cannot take "Try again" off the screen.
- "Save Profile" is also off while the load is still running on "Edit
  Profile". Before, a quick typist could save before the photo path had
  arrived, with the same loss.
- First-time setup ("Your Profile") is unchanged: there the request
  fails by design, because no profile exists yet.
- Tests: `ProfileFormSaveTests` (every combination of editing or not and
  the three load states, for saving and for "Try again").
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - "Edit Profile" with a connection: the form fills as before and
    "Save Profile" works.
  - Switch on flight mode, open "Edit Profile": the pane with "Try
    again" appears and "Save Profile" stays off even with weight and
    age typed in. Flight mode off, "Try again": the form fills, the
    pane goes, saving works, and the photo is still there afterwards.
  - Sign in with a fresh account: "Your Profile" can be saved as before.
- Backlog: B35 ticked.
