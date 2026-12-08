# 2026-12-08: B31, profile photos were uploaded three times too wide

- Not a backlog item until today. Found while reading the code for new
  backlog items (today's other pull request adds five); this one is small
  and certain, so it is fixed here and entered in the backlog as B31,
  ticked.
- The bug, in `ProfileImageService.resize`: the photo is scaled to at
  most 720 on its longest side and drawn with
  `UIGraphicsImageRenderer(size:)`. Without a format that renderer draws
  at the screen's scale, 3 on current iPhones, so "720" meant 2160
  pixels. A 4032 x 3024 camera photo became 2160 x 1620 pixels.
- What users saw: `normalizeForUpload` tries JPEG quality 0.82, 0.70,
  0.58 and 0.46 and gives up when the file is still above 300 KB with
  "Image is too large. Please pick a smaller photo." A detailed photo of
  3.5 million pixels is often above that, and there is nothing "smaller"
  to pick. Photos that passed were stored, and loaded by every phone in
  the lobby for each map pin and each "Live BAC" line, with nine times
  the pixels needed.
- The fix: draw at scale 1 (one line of setup), and round the target
  size to whole pixels. The limit of 720 has a name now
  (`maxProfileImageSide`). Nothing else changes; photos already uploaded
  stay as they are until their owner picks a new one.
- New tests in `ProfileImageResizeTests` (they run in the simulator, so
  the real renderer is used): a 4000 x 3000 picture comes out 720 x 540
  and under 300 KB; an upright 1500 x 3000 one comes out 360 x 720; a
  600 x 400 one keeps its size; data that is no picture is refused. The
  first two fail on the old code on any simulator with a scale above 1.
- Verified: build and unit tests in CI. Not tried with a real camera
  photo on a phone.
- Human check on a device:
  - "Edit Profile", choose a photo taken with the camera (the kind that
    was refused before, if you have met the "too large" message), "Save
    Profile": it saves, and the photo looks sharp in the hub's corner, on
    the profile screen and on a map pin.
  - In the Supabase storage browser the new file in `profile_pics` is
    well under 300 KB (roughly 50 to 150 KB) and 720 pixels on its
    longest side.
- Backlog: B31 added, ticked.
