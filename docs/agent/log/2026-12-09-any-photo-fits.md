# 2026-12-09: issue #127, no photo is "too large", and a chosen photo can be taken back

- Asked for in issue #127 by an owner: "can't upload anything above
  300kb ... I then can't unselect the picture".
- What was behind it:
  - The 300 KB is not only in the app. The `profile_pics` bucket in
    Supabase has a "file size limit" of 307,200 bytes (read from the
    bucket's settings today, nothing else was read). The app cannot go
    above that, and the agent does not change the project.
  - The limit was never about the photo the user picks: the app shrinks
    every photo itself. Until yesterday it shrank to 2,160 pixels
    instead of 720 (B31, fixed in #125), and a detailed photo of that
    size often stayed above 300 KB, so the app said "Image is too
    large". An app built before #125 still does that.
  - After such a message the photo stayed chosen, and "Save Profile"
    failed again and again. The only way out was to close the screen.
- Changed:
  - `ProfileImageService.normalizeForUpload` no longer gives up at 720
    pixels. Should a photo not fit there at any quality, it goes on to
    540, 400, 280 and 200 pixels. At 720 a JPEG is normally 60 to 200
    KB, so the extra steps are a safety net.
  - The profile screen no longer says "Max image size: 300 KB"; it says
    "Any photo works. It is made smaller before it is saved."
  - After choosing a photo there is a line under it: "Keep my current
    picture" (when a saved one exists) or "Remove this photo". It
    forgets the choice and the message about it.
  - The picker is emptied after each choice, so the same photo can be
    chosen again.
- Not changed: the limit itself. 720 pixels at 300 KB is more than the
  app shows anywhere (32 to 104 points), so raising it would cost
  storage and loading time for nothing visible. Taking away a picture
  that is already saved (a profile with no picture again) is not part
  of this; say so in an issue if it is wanted.
- Verified: build and unit tests in CI. Four new tests in
  `ProfileImageResizeTests`: with a limit that 720 pixels cannot meet,
  the photo comes out smaller and fits; the sides only get smaller; a
  limit of 100 bytes is still an error; the two button titles.
- Human check on a device:
  - "Edit Profile", choose a large, detailed camera photo, "Save
    Profile": it saves, no "too large".
  - Choose a photo, then tap "Keep my current picture": the old
    picture is back and "Save Profile" keeps it.
  - On a new account: choose a photo, tap "Remove this photo": the
    grey placeholder is back. Choose the same photo again: it appears.
- Backlog: nothing to tick; the work is tracked in issue #127.
- CI, first run: failed. `UserFacingErrorTests` pins the wording of the
  app's own errors and still expected "Image is too large. Please pick
  a smaller photo." The new tests passed. The expected text is now the
  new wording.
