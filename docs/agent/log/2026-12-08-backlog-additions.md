# 2026-12-08: five new backlog items, and B29's database box ticked

- Why: after today's pull requests the backlog has almost nothing left
  that the agent can start. What remains unticked is waiting for an owner
  (S2, S6, S7, S9, U6, U14, B27), for a migration file to be applied
  (S4, S11 step 1b, B5 step 4, B29, Q8 step 2), or for one of those
  (Q12). Only Q2 can still be continued. So the code was read again for
  new items.
- How: `LobbyBackendService`, the lobby screen's loading code, the
  profile and login screens, the photo and location services, and the
  widget were read against `supabase/schema.sql`. A sixth finding, the
  profile photo that is uploaded three times too wide, was small and
  certain enough to fix at once; it is today's #125 (B31) and not in
  this pull request.
- Added, each with the lines that show it and a way to fix it:
  - **S14**: the BAC every phone uploads is read by nobody, and each
    upload refreshes the age of a position left in the row, so an old
    pin can come back on everyone's map. First step needs no decision;
    stopping the upload altogether is `needs-owner`.
  - **B32**: once voting time is over, the Lock Screen vote buttons stay
    and every tap says "Please try again"; in the app the buttons stay
    on for up to 30 seconds. (B22 covered a motion that is already
    closed in the database, not one whose time has only run out.)
  - **B33**: logging a drink within seconds of a friend's "Made it home"
    can make this phone skip that message for good.
  - **B34**: Lock Screen quick add says "activated" when Live Activities
    are switched off; with two lobbies it can show the wrong lobby's
    name, and closing one lobby removes the other's buttons.
  - **U17**: closing the Google sign-in sheet shows "... check callback
    URL config in Supabase and Google."
- Seen and not added (the limit is five; a later run can take them up
  if they still hold):
  - Two members can open a motion in the same half minute; both are
    saved and only the newer one is shown. The app can narrow the gap; a
    full fix is a unique index (a migration).
  - A position that iOS hands over is uploaded as it comes, also a
    cached one from before or one that is a kilometre or two off;
    nothing looks at its age or accuracy.
- Ticked: the "Database" box of B29. Its file
  (`20261206110000_close_run_out_lobbies.sql`) was merged on 2026-12-07
  with #119, whose branch could not tick a box that only existed in
  #111. B29 itself stays open until an owner has applied the file.
- Not changed: section 0. Its lines still say "Waiting once its pull
  request is merged"; all seven of those pull requests are merged now,
  and none of the seven files has been applied to the live project
  (read from its catalogs today, no rows). Today's #124 adds an eighth
  line there, so this pull request leaves the section alone to keep the
  two from colliding.
- This pull request changes only `BACKLOG.md` and this file.
- Human must do: nothing, apart from reordering or deleting items that
  are not wanted. S14's second half asks for a decision.
