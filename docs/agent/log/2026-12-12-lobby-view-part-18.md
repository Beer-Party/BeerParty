# 2026-12-12: Q2 part 18, the invite code's state leaves LobbyView

- What is left of Q2 is the state of the lobby screen (about 55
  `@State` properties) and its loading code. The log of part 17 lists
  the groups to take one at a time. Three of them wait for open pull
  requests that change the same lines: location for #142 (B36), quick
  add for #145 (U18). Motions is free but is the largest; it is next.
  Today's is a small one from the "lifecycle" group that no open pull
  request touches: the invite code in the header.
- Before: three properties in `LobbyView` (`revealedInviteCode`,
  `shareableInviteCode`, `isRevealingInviteCode`) and the rules for
  them spread over one function: "Revealing..." while the code is
  fetched, the code shown for ten seconds, and kept after that so
  "Share invite code" stays.
- Now: one value, `InviteCodeReveal`
  (`Features/Lobby/InviteCodeReveal.swift`), made like
  `TwoTapConfirmation`: no UI, no network, no clock. The lobby screen
  still fetches the code and runs the ten seconds, and reports back.
- One thing is firmer than before. Each showing has a number, and the
  ten seconds only hide the showing they were started for. Before, the
  screen relied on cancelling the earlier timer alone. No change a
  user would see.
- Nothing else changes: same words, same ten seconds, same error line
  when the code cannot be fetched. `LobbyHeaderSection` is untouched.
- Eight new tests in `InviteCodeRevealTests`: nothing shown at first;
  fetching shows no code; a fetched code is shown and can be shared;
  after ten seconds it is hidden but can still be shared; an earlier
  tap's ten seconds do not hide a later showing; a failed fetch keeps
  what was fetched before; a failed first fetch leaves nothing to
  share; the ten seconds.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - Lobby header: tap "Reveal invite code". "Revealing..." for a
    moment, then "Invite code: ..." and "Share invite code".
  - After ten seconds the code line goes; "Share invite code" stays
    and still shares the right code.
  - Tap "Reveal invite code" again after about eight seconds: the
    code stays for a full ten seconds from the second tap.
- Next for Q2: the motions group (`motions`, `motionTargetText`,
  `motionDelayMinutes`, `isCreatingMotion`, `isRefreshingMotions`,
  `motionVoteInFlightID`, and `createMotion` to
  `resolveAndNotifyMotionsIfNeeded`), then location once #142 is
  merged and quick add once #145 is.
- Backlog: Q2 part 18 added and ticked; Q2 itself stays open.
