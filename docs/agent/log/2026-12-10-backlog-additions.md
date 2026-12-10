# 2026-12-10: five new backlog items

- Why: with today's pull requests (U17, B34, Q2 part 16, two for issue
  #128) the backlog again has almost nothing the agent can start. What
  is unticked waits for an owner (S2, S6, S7, S9, S14 step 2, U6, U14,
  B27), for a migration file to be applied (S4, S11 step 1b, B5 step 4,
  B29, Q8 step 2) or for one of those (Q12). Only Q2's last part (the
  view model) is left. So the code was read again.
- How: the hub, join, create, profile and login screens, the lobby
  screen's loading and location code, `LobbyBackendService`, the auth
  view model and the Lock Screen intents were read. Two of the findings
  came out of today's own work (B34 and U17).
- Added, each with the lines that show it and a way to fix it:
  - **B35**: "Edit Profile" whose load failed shows an empty form, and
    saving it wipes the photo, switches location sharing off and may
    change the gender.
  - **B36**: any failed read of the profile while a lobby loads (also
    on pull-to-refresh) counts as "sharing off": the switches go off,
    tracking stops and the member's position is cleared, silently.
  - **B37**: when the Lock Screen buttons find the lobby closed, the
    saved sign-in for them stays in the app group. Small (the token
    runs out within the hour). Waits for B32's pull request, same file.
  - **Q14**: two leftovers in `LoginView` (the unreachable developer's
    note, the rim on the mug orb), to do once #130 is merged.
  - **U18**: opening a lobby with quick add on most likely shows
    "Widget quick add activated." every time, because the switch
    reports the screen's own setting like a tap.
- Where they stand: B35 to B37 after B34, Q14 at the end of "Code
  health", U18 at the end of "UX". B37 would sit better under "Privacy
  and security", but the end of that section is being edited by the
  open pull request #132, and a line added next to it would collide.
- Not added, though noticed: `LobbyView`'s timers are probably created
  anew whenever the hub behind it redraws (about once an hour, with the
  token refresh), which restarts their count; and a re-join through
  "Join Lobby" sets the member's role back to "guest", a column nothing
  reads. Neither has an effect a user would see.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. B35 and B36 were found by reading; neither was
  reproduced on a phone. U18 is worded "most likely" for the same
  reason.
- What a human must do: reorder or delete items as you see fit. B36 is
  the one that matters most for the app's safety purpose (people
  walking home); it is placed after B34 only because items are added at
  the end of their section.
