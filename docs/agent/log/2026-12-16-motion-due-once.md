# 2026-12-16: B41, a motion is announced once

- Before: `notifyMotionArrivalIfNeeded` read the motion, and when
  `notified_at` was empty it wrote the time and added the "motion due"
  note. The write asked only for `passed = true`. Two phones whose
  30-second timers fell into the same second both read "empty", both
  wrote and both added a note, and every other phone said "Motion
  time: Head towards ..." twice.
- Now, two changes:
  - The write also asks for `notified_at` still being empty
    (`.is("notified_at", value: nil)`). The database lets the first
    phone through; the second gets no row back, and the code already
    returned false then, so it adds no note. This does not rely on the
    migration of S4 step 2 (not applied yet); once that is applied the
    database refuses the second write by its own rule as well.
  - `LobbyEventFeed.merge` treats a second "motion due" note for the
    same motion as the same notice, whoever wrote it. This covers a
    phone on an older app version, which still writes without the new
    condition. A repeated event moves the notice's time forward, so
    the next poll does not ask for that row again.
- Other kinds are untouched: two "made it home" taps by one member are
  still two notices; a "motion due" row whose motion id cannot be read
  is never folded into another.
- Five new tests in `LobbyEventFeedTests`: two prefixed rows for one
  motion are one notice; two events are one; two rows and two events
  are one, and the cursor is the later event's time; two different
  motions stay two; a second row and event in a later poll are not
  fresh, also when the full reload hands the row over again.
- The request itself (the new filter) cannot be unit-tested here; it
  needs the database.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones:
  - Open a motion with a short time ("Now" or the shortest choice),
    both vote "Aye", keep both phones on the lobby screen until the
    time is reached: each phone says "Motion time: Head towards ..."
    once.
  - In the Supabase table editor (an owner): the motion's
    `notified_at` is set, and `drinks` has one row starting with the
    motion-arrived prefix for that motion, not two.
- Backlog: B41 ticked.
