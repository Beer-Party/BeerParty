# 2026-12-12: five new backlog items

- Why: the backlog has almost nothing the agent can start. What is
  unticked waits for an owner (S2, S6, S7, S9, S14 step 2, U6, U14,
  B27), for a migration file to be applied (S4, S11 step 1b, B5 step
  4, B29, Q8 step 2), for one of those (Q12), or is in an open pull
  request (B35, B36, B37, Q14, U18). Only Q2's state and loading code
  is left, one group per run. Today's other work came from issue #147.
- How: the hub, the join and create screens, the email sign-in, the
  auth view model, the Live Activity service, the Lock Screen intent
  and the lobby, motion and drink functions of `LobbyBackendService`
  were read, next to `supabase/schema.sql`.
- Added, each with the lines that show it and a way to fix it:
  - **B38**: an invite code can be used once, for ever. The table has
    a rule "unique among all lobbies", closed ones included, next to
    an index "unique among open lobbies", which is what was meant. A
    group cannot use its usual code a second time, and when the old
    lobby belongs to strangers the error does not even name the code.
  - **B39**: without a connection (and a sign-in older than an hour)
    the hub most likely says "Please sign in again", empties the list
    and hides "Sign Out", although the user is signed in.
  - **B40**: two motions can be open at once, because "one at a time"
    is only checked on the phone; the older one cannot be voted on.
  - **B41**: "Motion time: Head towards ..." can be announced twice
    when two phones notice the motion in the same second.
  - **Q15**: the two theme colours that nothing uses once #148 and
    #150 are merged.
- Where they stand: B38 to B41 after B37, Q15 after Q14. B38 is the
  one a user is most likely to have met already.
- Not added, though noticed: the custom Lock Screen button of each
  lobby stays saved on the phone after the lobby is left or deleted
  and after sign-out (`LobbyQuickAddStore` says on purpose: it holds
  no account data, only a drink's name and size); opening a closed
  lobby shows the banner "Lobby closed. Drinking is disabled." at
  every visit and every pull-to-refresh, next to the "CLOSED" pill.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All four bugs were found by reading; none was
  reproduced on a phone. B38 and B40 can be seen in
  `supabase/schema.sql`; B39 rests on how the Supabase library renews
  a session, which is why it says "most likely".
- What a human must do: reorder or delete items as you see fit. To
  see B38: make a lobby, close it, and try to make another one with
  the same invite code.
