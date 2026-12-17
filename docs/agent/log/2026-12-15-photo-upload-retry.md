# 2026-12-15: S15, a failed profile save no longer leaves photos behind

- The bug: "Save" on the profile form first uploads the chosen photo
  under a new name and then writes the profile. When the second request
  failed, the file stayed in the public bucket with no profile pointing
  at it, and every further tap on "Save" uploaded the same photo again
  under another name. None of those files was ever deleted.
- Now the form remembers the uploads of this visit whose profile write
  failed (`UnsavedPhotoUploads`, no UI, no network):
  - A further "Save" with the same photo uses the file that is already
    in the bucket; nothing is uploaded a second time.
  - When a save works, every file of a failed try that the profile does
    not point at is deleted, together with the photo the profile had
    before (as until now).
- Decision made, say so if it should differ: the item offered "delete
  the file right after the failed write" or "keep it for the next try".
  The second was taken. A write whose answer got lost on the way may
  have been saved all the same; deleting the file then would leave a
  profile that points at nothing, on every member's screen.
- What is left: a user who leaves the form after a failed save without
  saving again leaves one file behind (one, not one per tap). Removing
  that needs a look at the saved profile first; it can be done with S7
  (deleting an account), which has to empty the user's folder anyway.
- Nothing a user sees changes, except that a second "Save" after a
  failed one is quicker.
- Tests: `UnsavedPhotoUploadsTests` (eleven): the same photo is not
  uploaded again; another photo is; the saved file is never a leftover;
  files of earlier tries go once a save works; the fallback name
  `avatar.jpg` is kept while the profile points at it; a file outside
  the user's folder is never named.
- Verified: build and unit tests in CI. Not tried on a phone; the
  failing profile write is hard to make happen by hand.
- Human check on a device:
  - "Edit Profile", choose a new photo, "Save Profile": the new photo
    is shown in the hub afterwards, as before.
  - If you want to see the fix: choose a photo, switch on flight mode
    right after tapping "Save Profile" (the upload must get through,
    the profile write must not), then flight mode off and "Save
    Profile" again. In Supabase, Storage, `profile_pics`, your folder
    then holds one file, not two.
- Backlog: S15 ticked.
