# 2026-12-18: five new backlog items

- Why: nothing on the backlog could be started today, so the run went
  to reading. What is unticked waits for an owner (S2, S6, S7, S9,
  S14 step 2, S17, U6, U14, B27, the swipe case of B43), for a
  migration file to be applied (S4, S11 step 1b, B5 step 4, B29, Q8
  step 2, U19's app step), for one of those (Q12), or is in an open
  pull request (B40's app part #170, B44 #171, Q17 #172, Q16 #173,
  B43's first step #174, Q2 part 22 #175). Q18 waits for #174, which
  changes the same function. The next part of Q2 (quick add) was not
  started: its four `@State` lines (62 to 65 of `LobbyView.swift`) lie
  directly under the ten lines #175 removes (52 to 61), and its
  functions lie between the ones #175 rewrites. No `agent-queue` issue
  is open. Six `agent` pull requests were open; none needed a repair
  (all green, no conflict, no comment).
- The database, read only (names of rules, functions, columns and
  indexes; no rows): none of the twelve files in section 0 has been
  applied. `drinks` has no `created_at`, no table is in the Realtime
  publication, there is no DELETE rule on `drinks` or `lobby_members`,
  `lm_insert_self` and `motions_update_member` are still there, and
  `motions` has no unique index for one open motion. The project is
  active, not paused.
- How: the app's start and sign-in (`BeerPartyApp`, `RootView`,
  `AuthViewModel`, the three sign-in files, `EmailSignInView`), the
  profile screen and `ProfileImageService`, the join screen, the
  timers, loading, refresh, close, delete and location functions of
  `LobbyView`, `LocationTrackingService`, `LobbyPolling`,
  `LobbyEventFeed`, `LiveBACRows` and `LiveBACSection`, the close,
  delete and motion requests in `LobbyBackendService`, `Info.plist`,
  the entitlements and the CI workflow were read.
- Added, each with the lines that show it and a way to fix it:
  - **S18**: a saved profile photo can be replaced but not removed,
    and the save as written could not clear the column.
  - **S19** (`needs-owner`): the Lock Screen buttons' access token is
    kept in the app group's `UserDefaults`, not in the Keychain. Small
    risk; the proper fix needs an entitlement, so the owners decide.
  - **Q19**: with background sharing on, all four timers of the lobby
    screen keep firing behind the lock screen, about twenty requests
    a minute. Worded "most likely": it follows from the code and from
    how iOS keeps an app with background location running; it was not
    measured on a phone.
  - **U20**: who has made it home is one passing line in the banner
    and is shown nowhere afterwards.
  - **U21** (after #171): with "Precise Location" off, B44 lets no
    position through and the screen does not say why. Taken from the
    log of B44.
- Where they stand: S18 and S19 at the end of section 1, Q19 at the
  end of section 3, U20 and U21 at the end of section 4. The open pull
  requests change `BACKLOG.md` at B40, B43, B44, Q2, Q16 and Q17 only;
  this branch was merged with all six in a scratch copy without
  conflict.
- Not added, though looked at:
  - CI still prints the last 200 lines of the build only (noted on
    2026-12-13). There are 643 tests now; a failing test's own message
    can lie above the cut, with only its name at the end. Left out
    again because no failure so far was unreadable.
  - `BeerPartyApp.onOpenURL` hands every `beerparty://` address to
    `supabase.auth.session(from:)`. Whether another app could sign
    this phone into a foreign account that way depends on the Supabase
    library refusing a callback it did not start (PKCE); not certain
    enough from reading.
  - Nothing tells a member about "Motion time" or "made it home" while
    the app is closed; the app sends no notifications at all. That is
    a feature and a new permission prompt, so it is a question for the
    owners rather than an item: say so in an `agent-queue` issue if
    you want it.
  - `deleteLobby` sends four deletes that the database ignores today
    (B27) before the one that works; harmless.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All five were found by reading; none was reproduced on
  a phone.
- What a human must do: read the five items; delete, reorder or tag
  them as you see fit, and decide S19. To see U20: one phone taps
  "Made it home", a second phone opens the lobby a minute later and
  looks for any sign of it. The agent starts S18, Q19 and U20 on a
  later run once they are on `main`.
