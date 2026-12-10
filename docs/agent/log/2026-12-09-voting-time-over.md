# 2026-12-09: B32, no vote buttons that can only fail once voting time is over

- Backlog item B32.
- A motion whose voting time has passed keeps `status = 'active'` until
  a phone with the lobby screen open asks the database to count. The
  database refuses every vote from the closing time on.
- Lock Screen (`BeerPartyWidget/AppIntent.swift`, `MotionVotingState`):
  before sending a vote the buttons already asked for the motion's
  `status`. They now ask for `status,voting_closes_at`, and an "active"
  motion whose time has passed counts as over: the answer is "Voting on
  this motion is over." and the two buttons go away, where it used to
  be "Couldn't send your vote. Please try again." on every tap. Without
  a readable time the status alone decides, as before.
- In the app (`ActiveMotionSection`): the section looks at the clock
  once a second while it is on screen. From the closing time on, "Aye"
  and "Neigh" are switched off and the line "Voting closes ..." (which
  started to count upwards) becomes "Voting is over. Counting...". The
  result follows with the lobby screen's next refresh, at most 30
  seconds later, as before.
- The phone's clock decides, as it does for the 30-second check. A
  phone whose clock runs ahead switches the buttons off that much
  early.
- Not changed: the Lock Screen cannot take its buttons away by itself
  at the closing time; they go with the first tap after it, or when the
  app is opened.
- Tests: six new ones in `MotionVotingStateTests` (open until the time,
  over from the time on, with and without fractions of a second; no
  readable time; a decided motion; the columns asked for; the moment
  itself).
- Verified: build and unit tests in CI.
- Human check on a device (two phones, one lobby):
  - Propose a motion "in 5 min", vote on neither phone, keep the lobby
    open on phone A. At the closing time: "Aye" and "Neigh" turn off
    and the line says "Voting is over. Counting..."; within half a
    minute the result appears.
  - Same again with both phones locked and Lock Screen quick add on:
    after the closing time tap "Aye" on the Lock Screen. It says
    "Voting on this motion is over." and the buttons disappear.
  - Before the closing time, a Lock Screen vote still works.
- Backlog: B32 ticked.
