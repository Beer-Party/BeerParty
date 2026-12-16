# 2026-12-16: Q2 part 21, the list of motions leaves LobbyView

- The rest of the motions group named in the logs of parts 19 and 20
  (#154 is merged, so nothing was in the way).
- Before: three properties in `LobbyView` (`motions`,
  `isRefreshingMotions`, `motionVoteInFlightID`), and in the view the
  rules "the newest open motion is the active one", "the decided ones
  are the past ones", "a second read waits for the first unless it is
  forced" and "which decided motions are to be announced now".
- Now: one value, `LobbyMotionList`
  (`Features/Lobby/LobbyMotionList.swift`), made like `MotionProposal`
  and `DrinkCorrection`: no UI, no network. `replace(with:)` takes what
  was read; `active`, `past` and `targetText(of:)` answer the screen;
  `beginRefresh(force:)` / `finishRefresh()` and `beginVote(on:)` /
  `finishVote()` hold the two "on its way" marks;
  `dueForAnnouncement(in:now:)` picks the motions for "Motion time:
  Head towards ...". `LobbyView` still sends every request
  (`castMotionVote`, `refreshMotionsIfNeeded`,
  `resolveAndNotifyMotionsIfNeeded`) and still says the sentences.
- Nothing a user sees changes. The order of steps in the three
  functions is as before, including that a forced read (after the
  user's own motion or vote) starts while another is running.
- `LobbyView.swift` is 1,425 lines (was 1,436) and has three `@State`
  properties fewer.
- Twelve new tests in `LobbyMotionListTests`: nothing at first; open
  and decided motions are told apart; of two open ones the newer is
  active, in either order; none open gives none; a new read replaces
  the list; the target is found by motion; a second read waits, a
  forced one does not; a vote marks its motion until finished, also
  across the reload; a passed motion whose time has come is due; one
  that is early, failed, announced or still open is not; several due
  ones keep their order.
- Open pull requests that change `LobbyView.swift` (#160, #161) were
  compared line by line and merged together with this branch in a
  scratch copy: no conflict. Today's B41 (#165) changes
  `LobbyBackendService` and `LobbyEventFeed`, not the view.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby:
  - Create a motion: it appears under "Active Motion" on both (on the
    other phone within 30 seconds).
  - Vote "Aye" on one phone: both buttons are greyed out for a moment,
    then "Aye vote submitted." and the count goes up.
  - When all have voted, or after ten minutes, the motion moves to
    "Past Motions" with its result.
  - When a passed motion's time is reached: "Motion time: Head towards
    ..." once.
- Backlog: the lines for parts 19 and 20, which their logs left for a
  later run (#152 has been merged), and the line for part 21. Q2
  itself stays open.
- Next for Q2: location once #160 is merged (it adds `isLeavingLobby`
  to that group), then quick add, lifecycle, drinks and the load.
