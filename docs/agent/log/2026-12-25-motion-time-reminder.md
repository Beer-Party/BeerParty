# 2026-12-25: U23, "Motion time" as a notification on the phone

- Before: when a motion had passed and its time came, the lobby screen
  said "Motion time: Head towards ..." in its banner. A phone in a
  pocket said nothing; the app sent no notification of any kind.
- Now: when the lobby screen reads that a motion has passed and its
  time is still ahead, the phone plans a local notification for that
  time: the lobby's name as the title, the banner's sentence as the
  text, the default sound. It is planned once per motion (under the
  motion's id) and taken back when the lobby is closed, left, deleted
  or gone, when the motion is no longer there, and when the user signs
  out.
- Nothing is sent to a server. This reaches every phone that had the
  lobby open between the result and the time. A phone that never saw
  the result is not reached: that needs a push from the server (an
  APNs key and an edge function), which stays open under U23 and is
  for the owners.
- **A new permission prompt.** iOS asks "BeerParty would like to send
  you notifications" the first time a user proposes a motion or votes
  (not at launch, and once only). After "Don't Allow" nothing is
  planned and nothing else changes; the banner works as before.
  Owners: if you do not want this prompt, close the pull request or
  say so there.
- While the app is open at the time of the motion, iOS shows no
  notification (the app has no handler for that, on purpose): the
  banner says it, as before.
- How:
  - `MotionReminders.plan(...)` decides, from the motions as read, the
    lobby's state and the names of the notifications already waiting,
    what to plan and what to take back. No UI, no notification centre.
  - `MotionReminderService` asks for permission, reads the waiting
    notifications, and does what the plan says
    (`UNUserNotificationCenter`).
  - `LobbyView`: after each read of the motions (every 30 seconds and
    after an own motion or vote) the plan is carried out; permission
    is asked after an own motion or vote; when the lobby stops being
    open the notifications are taken back.
  - `LobbyViewBackendCoordinator.leaveLobby` and `deleteLobby` take
    them back after the request worked; `AuthViewModel.signOut` takes
    back all of them.
- Why the taking back for "leave" and "delete" is in the coordinator
  and not next to the other clean-up in `LobbyView`: those lines are
  changed by the open pull request #194 (Q2 part 28). The lines this
  branch changes in `LobbyView.swift` were checked against its diff;
  none is next to one of its hunks.
- A motion due in less than five seconds is not planned
  (`MotionReminders.shortestLead`): the screen that just read it is
  open and says it itself.
- With B45's file (the database sets the times) nothing here changes;
  the time used is `target_at` as read.
- Nineteen new tests in `MotionRemindersTests`.
- Not covered by tests, and not tried: everything iOS does (the
  prompt, the planning, the delivery). CI checks that it builds.
- Human check on two phones in one lobby (this one matters, nothing of
  it could be tried here):
  - Phone A proposes a motion "in 5 min": iOS asks for permission on A.
    Phone B votes: iOS asks on B. Allow on both.
  - Both vote "Aye". Lock both phones. At the time, both show
    "Motion time: Head towards ..." with the lobby's name, with sound.
  - Again, but with phone A left open on the lobby screen: A shows the
    banner and no notification; B (locked) shows the notification.
  - Again, and the host taps "Closing Time" before the time: no
    notification arrives on either phone (B needs up to 30 seconds
    with the lobby open, or the next time it opens it, to learn of the
    closing; a B that stays locked the whole time still gets it. That
    is the limit of doing this without a server).
  - Again, and phone B leaves the lobby before the time: nothing on B.
  - "Don't Allow" on a fresh install: everything else works as before.
- Backlog: U23 ticked as "first step done"; the server push is named
  there as the part that is left.
