# 2026-12-21: five new backlog items

- Why: one piece of work could be started today (Q2 part 25, #185).
  Everything else that is unticked on `main` waits for an owner (S2,
  S6, S7, S9, S14 step 2, S17, S19, U6, U14, B27, the swipe case of
  B43), for a migration file to be applied (S4, S11 step 1b, B5 step
  4, B29, Q8 step 2, U19's app step), for one of those (Q12), or is in
  an open pull request (U20 #177, Q19 #178, U21 #179, Q18 #180, S18
  #181, Q2 parts 23 and 24 #182 #183). S20, Q20 and U22 exist only in
  #184 and are not started before they are on `main`. No `agent-queue`
  issue is open. The eight open `agent` pull requests needed no
  repair: all green, no conflict, no comment.
- The database, read only (names of rules, functions, columns,
  indexes and constraints; no rows): as on 2026-12-20, none of the
  twelve files in section 0 has been applied. `join_lobby` and
  `create_lobby` exist only in their old one-argument forms, `drinks`
  has no `created_at`, no table is in the Realtime publication,
  `lobbies_invite_code_key`, `lm_insert_self` and
  `motions_update_member` are still there. The project is active, not
  paused.
- Read this time: `AuthViewModel`, `SignedInAccount`, `EmailSignIn`,
  `EmailSignInView`, `AppleSignIn`, `GoogleSignIn`, the sign-in
  functions of `LoginView`, `BeerPartyApp`, `RootView`,
  `Supabase.swift`, `Info.plist` and the permission texts in the
  project file, the entitlements, `PreLobbyView`, `LobbyListItem`,
  `LockScreenQuickAdd`, `LobbyLiveActivityService`,
  `LocationTrackingService` and the small location types, the
  lifecycle, motion, roster and position requests of
  `LobbyBackendService`, the timers and the location, motion and
  notice functions of `LobbyView`, `LiveBACSection`, `LiveBACRows`,
  `MotionTally`, and in `supabase/schema.sql` the tables `motions`
  and `member_state` with their triggers and rules.
- Added, each with the lines that show it and a way to fix it:
  - **B45**: a motion's `target_at` and `voting_closes_at` are the
    proposer's phone clock; the database only fills them in when they
    are missing. A wrong clock shifts the vote and the "Motion time"
    for the whole lobby or gets the motion refused; a modified app
    can send any times. Migration first (the trigger always sets
    them), then the app stops sending them.
  - **B46**: `member_state.updated_at`, the age of a position, is the
    sending phone's clock. A slow clock hides the member from
    everybody else's map; a time ahead outlives the clean-up of S5.
    One migration file with a trigger; no app change.
  - **Q21**: the map refresh sends three requests every 20 seconds,
    two of them for names and photos the screen already holds. Read
    the positions only and join them with the roster in a tested
    function.
  - **Q22**: the read of the two sharing switches asks for weight,
    age, gender and the photo path as well; the 30-second member
    check asks for nicknames it does not use.
  - **U23**: "Motion time" is a banner on the lobby screen and
    nothing else; the app sends no notification. First step without a
    server: a local notification planned when a passed motion is
    seen. It adds a permission prompt, which the item says to the
    owners.
- Where they stand: B45 and B46 at the end of section 2; Q21 and Q22
  between Q16 and Q17; U23 between U18 and U19. Not at the ends of
  sections 3 and 4, where they would belong by age: #184 adds Q20 and
  U22 there (and S20 at the end of section 1), and lines added at the
  same place would conflict with it. Owners: move them as you like.
  This branch was merged with all eight open branches, and with #185,
  in a scratch copy without conflict.
- Looked at and not added:
  - `BeerPartyApp.onOpenURL` hands every `beerparty://` address to
    `supabase.auth.session(from:)`. Nothing in the app sends such a
    link any more (Google's answer comes back inside its own sheet,
    the email sign-in is a typed code), so it is most likely a
    leftover of the magic link (Q6). As far as could be told without
    running it, the library only accepts an address that fits a
    sign-in this phone started itself, so no harm was found; removing
    it needs a try of Google sign-in on a phone first. Not sure
    enough for an item.
  - The custom Lock Screen drink is saved per lobby
    (`lobby.quickadd.custom.<lobby id>` in the shared defaults) and
    never removed, also not when the lobby is deleted or the user
    signs out. A few bytes per lobby, and no account data.
  - "Delete Lobby" sends four deletes that change nothing before the
    one that does (the rows go with the lobby through the foreign
    keys). Harmless; it becomes one request with `create_lobby`'s
    counterpart, if S11 ever gets one.
  - `AuthViewModel.loadInitialSession` still carries the comment
    "B6 lives here". Too little for an item; it can go with the next
    change to that file.
  - The BAC write was checked for moving `updated_at` (it would make
    an old position look fresh): it does not, since S14.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently. All five were found by reading the app and
  `supabase/schema.sql`; none was reproduced on a phone.
- What a human must do: read the five items; delete, reorder or tag
  them as you see fit. For U23, say if you do not want a permission
  prompt for notifications. The agent starts Q21, Q22, U23 and the
  migration files of B45 and B46 on later runs once the items are on
  `main`.
