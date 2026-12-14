# 2026-12-14: two new backlog items

- Why: the backlog on `main` has nothing the agent can start except
  Q2 (today's other pull request, #156). What is unticked waits for an
  owner (S2, S6, S7, S9, S14 step 2, U6, U14, B27), for a migration
  file to be applied (S4, S11 step 1b, B5 step 4, B29, Q8 step 2), for
  one of those (Q12), or is in an open pull request (B35, B36, B37,
  Q14, U18). The eight items of the last two days (B38 to B41, Q15,
  S15, S16, U19) are in the open pull requests #153 and #155 and not
  on `main` yet; they were not started, because the owners have not
  seen them. The two `agent-queue` issues (#128, #147) have no step
  left that is not in an open pull request. Fourteen `agent` pull
  requests were open, so this is the one slot that was left.
- How: the join screen, the email sign-in, the Lock Screen intents,
  `LobbyLiveActivityService`, the loading, refresh, close and delete
  functions of `LobbyView`, their requests in `LobbyBackendService`
  and the rules for `drinks`, `motions` and `motion_votes` in
  `supabase/schema.sql` were read.
- Added, each with the lines that show it and a way to fix it:
  - **S17**: the database accepts drinks for a closed lobby and for
    any time; only the app checks. B11 left this "for S1" and nothing
    took it up.
  - **B42**: pull-to-refresh in the lobby runs inside SwiftUI's own
    refresh task, which the hub avoids on purpose; it most likely ends
    in "Couldn't load the lobby" now and then.
- Two, not five: nothing else read today was certain enough to write
  down.
- Where they stand: S17 before S14, B42 before B34. These places were
  chosen so that this pull request does not conflict with #153 (adds
  after B37 and after Q14), #155 (adds after S14 and after U18), the
  ticks of #141 to #145 or the Q2 line of #152; checked by merging all
  of them with this branch in a scratch copy.
- Not added, though noticed: joining a lobby again with its code sets
  the host's role to "guest" (`joinLobby` upserts the role); nothing
  reads the role, and the `join_lobby` function of S11 step 1a keeps
  it. The rule `motion_votes_update_own` does not ask that a changed
  vote stays with its motion and lobby; that belongs to Q12. A member
  whose phone clock is more than five minutes behind never appears on
  the map (the age of a position is the sending phone's time against
  the reading phone's); phones set their clock by themselves, so this
  was left out.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. Both were found by reading; neither was reproduced on a
  phone. The live database was not touched or read.
- What a human must do: reorder or delete items as you see fit. To
  see B42: open a lobby, pull down a few times and watch the status
  line at the bottom.
