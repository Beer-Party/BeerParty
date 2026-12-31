# Backlog

Ranked. The agent takes the first unchecked item that is not `needs-owner`.
Owners: reorder, delete or add freely. `needs-owner` means it is blocked on a
decision or an action only an owner can take.

## 0. Migrations waiting for an owner to apply

Files in `supabase/migrations/` that are merged but not yet run against the live
project. The agent never applies them. Owner: run the file in the Supabase SQL
editor, then tick the line.
To see which files have been run, paste
`supabase/checks/which_migrations_are_applied.sql` into the SQL editor; it
changes nothing (Q24). A pull request that adds a migration file adds its
line to that check.

**Where this stands on 2026-12-23** (the database was read, names of rules,
functions, columns and indexes only): all twelve unticked files below are
merged and on `main`, and none of them has been applied. "Waiting once its
pull request is merged" in the lines below is out of date; each of them
waits for an owner only. S4, S11 step 1b, B5 step 4, B29, Q8 step 2, U19's
app step and Q12 cannot go on until they are run.
**Order:** running the twelve in the order of their file names (oldest
first) fits every "run this before that" in the lines below and in the
files' own headers, and each file says it is safe to run more than once.
Two things beside that: hold `20261130110000_motion_results_by_database_only.sql`
back until every phone in use has an app version from 2026-11-29 or later,
and after `20261206110000_close_run_out_lobbies.sql` run the
`cron.schedule` lines at its end once.
`20261206100000_fix_lobby_events_insert_rule.sql` says "run this one first"
because it is the most pressing (until then `lobby_events` takes no rows at
all), not because another file needs it: it can be run first or in its
place in the order. If only one file is run today, take that one.

- [ ] `20261206100000_fix_lobby_events_insert_rule.sql` (B5 step 3c).
  Waiting once its pull request is merged. Run this one first: until it
  is applied the database refuses every new row in `lobby_events`.
- [ ] `20261127120000_join_and_create_lobby_functions.sql` (S11 step 1).
  Waiting once its pull request is merged. It only adds two functions;
  nothing changes for users.
- [x] `20261112110000_fix_close_expired_motions_tally.sql` (S3). Applied
  2026-11-26.
- [x] `20261113110000_clear_stale_member_locations.sql` (S5). Applied
  2026-11-26, with the pg_cron job (every 15 minutes).
- [x] `20261115110000_create_lobby_events.sql` and
  `20261125110000_allow_made_it_home_after_closing.sql` (B5 step 2, U12).
  Applied 2026-11-26.
- [ ] `20261206110000_close_run_out_lobbies.sql` (B29, database part).
  Waiting once its pull request is merged. After running the file, also
  run the `cron.schedule` lines at its end once (every 15 minutes).
- [ ] `20261127110000_drinks_volume_abv_limits.sql` (B9b). Waiting once its
  pull request is merged.
- [ ] `20261215110000_invite_code_free_after_closing.sql` (B38). Waiting
  once its pull request is merged. Until it is run, a code that any lobby
  ever had stays taken. `20261127120000_join_and_create_lobby_functions.sql`
  was changed with it; if that file was applied before 2026-12-15, run it
  once more.
- [ ] `20261129110000_leave_lobby_and_own_drink_rules.sql` (B27). Waiting
  once its pull request is merged. Before running it, try "Leave Lobby" and
  "Edit Drink" on a phone once, to see the bug; afterwards try them again.
- [ ] `20261216110000_drinks_created_at_for_edit_window.sql` (U19 step 1).
  Waiting once its pull request is merged. Run it after the file of B27
  in the line above (run before it, B27's file would put the old rules
  back; then run this one once more). Nothing changes for users of the
  current app; the next app step needs it.
- [ ] `20261130110000_motion_results_by_database_only.sql` (S4 step 2).
  Waiting once its pull request is merged. Run it only when every phone in
  use has an app version from 2026-11-29 or later (it contains #80); an
  older version can then no longer close a motion whose voting time ran out.
- [ ] `20261216100000_one_open_motion_per_lobby.sql` (B40, database part).
  Waiting once its pull request is merged. It closes all but the newest
  open motion of a lobby, should there be two, and then lets the database
  refuse a second one; it can be run before or after the other files in
  this list.
- [ ] `20261224100000_motion_times_by_database_only.sql` (B45 step 1).
  Merged with its pull request. The database then sets the three times of
  a new motion itself, whatever the phone sent. Nothing changes for users
  whose phone has the right time; it can be run before or after the other
  files in this list.
- [ ] `20261204110000_no_rights_for_signed_out_clients.sql` (S12). Waiting
  once its pull request is merged. Nothing changes for users; it can be run
  before or after the other files in this list.
- [ ] `20261208110000_realtime_for_drinks_events_motions.sql` (Q8 step 1).
  Waiting once its pull request is merged. Nothing changes for users until
  an app version listens; it can be run before or after the other files in
  this list.
- [ ] `20261215100000_drinks_insert_open_lobby_and_time.sql` (S17). Waiting
  once its pull request is merged. Nothing changes for users of the current
  app; it can be run before or after the other files in this list.
- [ ] `20261224110000_position_time_by_database_only.sql` (B46). Merged
  with its pull request. The database then dates every position itself,
  whatever time the phone sent. Nothing changes for users whose phone has
  the right time; it can be run before or after the other files in this
  list.

`supabase/schema.sql` shows the database as it was after the four files
applied on 2026-11-26.

## 1. Privacy and security

- [x] **S1: put the database schema in the repo.** Only the motions
  tables are in git (`supabase_motions.sql`). `lobbies`, `lobby_members`,
  `member_state`, `drinks`, `profiles`, `lobby_member_bac_params` and all their RLS
  policies exist only in the Supabase project. Done 2026-11-26:
  `supabase/schema.sql` is a snapshot of tables, functions, triggers, policies,
  grants and storage rules, for reading, not for running. What it showed is in
  S2, S6, S11, B27 and B28, and in
  `docs/agent/log/2026-11-26-schema-snapshot.md`.
- [ ] **S2 `needs-owner` (after S1): joining a lobby should not require every
  signed-in user to be able to read the `lobbies` table.** `joinLobby` looks a lobby
  up by `invite_code` before the user is a member, and `MakeLobbyView` checks code
  uniqueness the same way, so the select policy must let non-members read lobby rows,
  invite codes included. Anyone with an account could then list codes, join, and see
  members' live locations. Fix: a `join_lobby(code, nickname)` security-definer
  function, lobby rows readable by members only, generated codes instead of
  user-chosen ones (minimum is 4 characters today).
  Confirmed 2026-11-26 from the schema: the policy `lobbies_select_active` lets
  every signed-in user read every open lobby, invite code included. A
  `join_lobby(p_invite_code)` function already exists in the database (unused
  by the app, no nickname, exact upper-case match); the fix can replace it.
  S11 is the more urgent half of this.
- [x] **S3: `close_expired_motions` passes motions it should fail.** The query joins
  votes and members in one pass, so the aye count is multiplied by the member count:
  one aye in a five-person lobby counts as 5/5. Fix with separate subqueries
  (migration file only). Done 2026-11-12 in
  `supabase/migrations/20261112110000_fix_close_expired_motions_tally.sql`.
- [ ] **S4 (after S1): decide motion results on the server.** Today whichever phone
  polls first computes `passed` and writes it, using a member list that can be stale,
  and the update policy lets any member write any column. Move the tally into a
  function and narrow the policy.
  - [x] Step 1, 2026-11-28: the app no longer writes a result. It asks the
    database to close what is due (`close_expired_motions`, in the database
    since S3) and reads the result back. No migration.
  - [x] Step 2, 2026-11-30: written as
    `supabase/migrations/20261130110000_motion_results_by_database_only.sql`
    (section 0); `needs-owner` from here, an owner applies it. The trigger
    `close_motion_when_all_members_voted` becomes a definer function, and
    members keep one right on `motions`: to set `notified_at` once, on a
    passed motion that is due. No app change was needed for that.
- [x] **S5: stop keeping last-known locations.** `member_state.lat/lng` is cleared
  only when the user turns sharing off. Leaving the lobby view, the lobby closing or
  the 5-hour tail ending all leave the last coordinates in the table. Clear on those
  events in the client, and add a server-side expiry migration. Done 2026-11-13
  (client clear plus
  `supabase/migrations/20261113110000_clear_stale_member_locations.sql`).
- [ ] **S6 `needs-owner` (after S1): check that other members cannot read
  `profiles.weight`, `age`, `gender`.** The client reads other members'
  `profile_pic_path` from `profiles`, so the select policy allows cross-user reads
  of at least that table.
  Confirmed 2026-11-26 from the schema: they can. `profiles_select_same_lobby`
  lets anyone who shares a lobby with a user read that user's whole profile
  row, so weight, age and gender too (the app only asks for the photo path,
  but a modified client can ask for everything). Fix as a migration file: a
  view or function that gives other members only `id` and `profile_pic_path`,
  and the table itself readable by its owner only; the app's two photo
  queries then read from that. The decision an owner has to make is only
  whether to apply it.
- [ ] **S7 `needs-owner` (after S1): there is no way to delete an account.** The
  app creates accounts (Google sign-in plus a profile with weight, age, gender and
  a photo) but only offers "Sign out". App Store review guideline 5.1.1(v) expects
  in-app account deletion, and users cannot remove their data themselves. Needs an
  owner decision on what is deleted (profile, photo, drinks, memberships, lobbies
  the user created) and a server-side function, since the app cannot delete an
  auth user with the anon key. Found 2026-11-17.
- [x] **S8: signing out leaves the Lock Screen quick-add signed in.**
  `PreLobbyView.signOut` only calls `supabase.auth.signOut()`. The quick-add
  context in the shared app group (`lobby.quickadd.context`, which holds the
  access token) and the Live Activity are removed only by lobby-screen actions
  (leave, close, delete, switching the toggle off). After sign-out the Lock Screen
  buttons therefore keep adding drinks and votes as the previous user until the
  token expires (up to an hour), and the token stays on disk. Call
  `LobbyLiveActivityService.endContext()` on sign-out and on the signed-out auth
  event. Found 2026-11-18. Done 2026-11-19.
- [ ] **S9 `needs-owner`: profile photos can be fetched by anyone who has the
  link.** `ProfileImageService.publicImageURL` uses `getPublicURL` on the
  `profile_pics` bucket, so the bucket is public: a photo at
  `<user id>/avatar.jpg` loads without signing in, for ever, and also after the
  user has left every lobby. Owner decides: keep it public (simple, and user ids
  are hard to guess), or make the bucket private and have the app ask for
  short-lived signed links, readable only by people who share a lobby with the
  user. The second needs a storage policy change in Supabase, which only an owner
  can make. Found 2026-11-20.
- [x] **S10: after "Made it home" the map goes on showing where the member
  lives.** `sendMadeItHome` writes the message and nothing else. If location
  sharing is on, the phone keeps uploading its position while the lobby
  screen is open (and in the background, when that is switched on), so the
  pin that the whole lobby sees now marks the member's home, until they
  switch sharing off themselves or the five hours after closing are over.
  Friends want to know that someone arrived, not the address. After a
  successful "Made it home", end location sharing for this lobby visit
  (`endLocationSharing()`, which also clears the stored position) without
  changing the saved profile setting, and say so in the status line ("...
  Your location is no longer shared."). The decision "does sending this stop
  sharing" can be a small tested function. Found 2026-11-26.
- [x] **S13: the app has no privacy manifest.** Apple asks every app, and
  checks the extensions inside it as well, for a file
  `PrivacyInfo.xcprivacy` that names the "required reason" system
  functions it uses and the kinds of data it collects; an
  upload to App Store Connect without one is answered with a warning mail
  (ITMS-91053) and can be refused. There is none in the repo. The app and
  the widget both use `UserDefaults`, which is on Apple's list: the shared
  app group for the Lock Screen buttons (`LobbyQuickAddStore`, app and
  widget) and the standard one for the remembered nickname
  (`LastNickname`, app only). Add `BeerParty/PrivacyInfo.xcprivacy` and
  `BeerPartyWidget/PrivacyInfo.xcprivacy` (both folders are synchronised
  with their targets, so no project-file change): no tracking, no tracking
  domains, `NSPrivacyAccessedAPICategoryUserDefaults` with reason `1C8F.1`
  (app group) in both and `CA92.1` (the app's own) in the app, and the data
  the app collects, each linked to the user and used for app functionality
  only: email address, user id, precise location, photos, and body weight,
  age and gender. An owner compares that list with the privacy answers in
  App Store Connect before the first upload; say so in the pull request.
  Found 2026-12-01. Done 2026-12-04; the comparison with App Store Connect
  is still an owner's to do (list in
  `docs/agent/log/2026-12-04-privacy-manifest.md`).
- [ ] **S11: any signed-in user can put themselves into any lobby, without
  the invite code.** The insert policy `lm_insert_self` on `lobby_members`
  only checks `user_id = auth.uid()`: not the invite code, not even whether
  the lobby is open. (A second, stricter policy exists next to it, but one
  passing policy is enough.) Together with `lobbies_select_active` (S2), which
  lists every open lobby's id, someone with an account and a modified client
  can join every open lobby and then read what members can read: live
  locations, drinks, and the weight, age and gender of every member (S6).
  `ms_insert_self` on `member_state` has the same gap. Fix as a migration
  file: drop `lm_insert_self` and `ms_insert_self`, and let a member row be
  created only through a `join_lobby(code, nickname)` function that checks
  the code (and a `create_lobby` function for the host), with the app
  switched to call them. That is most of S2, so do them together, in two
  steps so that phones on the old version keep working: first a migration
  that only adds the two functions, and the app calling them; then, once
  that version is on the phones, a second migration that drops the two loose
  policies and `lobbies_select_active`. Found 2026-11-26.
  - [x] Step 1a, 2026-11-27: the two functions, as
    `supabase/migrations/20261127120000_join_and_create_lobby_functions.sql`.
  - [ ] Step 1b (after an owner has applied that file): the app calls
    `join_lobby` and `create_lobby` instead of reading `lobbies` and
    inserting the rows itself.
  - [ ] Step 2 (after step 1b has shipped): a migration that drops
    `lm_insert_self`, `ms_insert_self` and `lobbies_select_active`.
- [x] **S12: a client that is not signed in still has rights on every
  table and can call the database functions.** The app's public key (it is
  inside the app, so anyone can read it) acts as the role `anon`.
  `supabase/schema.sql`, section 7, shows `anon` holding INSERT, SELECT,
  UPDATE and DELETE on all ten tables, and section 4 shows
  `close_expired_motions`, `is_lobby_member`, `join_lobby(text)` and
  `create_lobby(text)` callable by `anon`. Today only the row rules stand in
  the way, and several of them are written "to public" and rely on
  `auth.uid()` being empty; one loose rule (as `lm_insert_self` was, S11)
  would then be open to people without an account. `is_lobby_member(lobby,
  user)` already answers anyone who has two ids whether that user is in that
  lobby, and `close_expired_motions()` without an argument closes due
  motions in every lobby for any caller. The app never talks to these
  tables signed out (login only uses the auth service; the Lock Screen
  buttons send the user's own token). Fix as a migration file: take all
  table rights in `public` from `anon`, take EXECUTE on the functions from
  `anon` and `public` (keep `authenticated`; the row rules call
  `is_lobby_member` as the signed-in user), and let
  `close_expired_motions` refuse a caller who is not a member of the lobby
  it is asked about. Check first, read only, that nothing in the app or the
  widget sends a request without a user token. Found 2026-11-30.
  Written 2026-12-04 as
  `supabase/migrations/20261204110000_no_rights_for_signed_out_clients.sql`
  (section 0); `needs-owner` from here, an owner applies it. No app change
  was needed.
- [ ] **S17 `needs-owner` (fix written 2026-12-15): the database takes
  drinks for a lobby that closed long ago, and for any time of day.** The only rule for new rows in `drinks`,
  "user inserts own drinks" (`supabase/schema.sql`, section 6), asks for
  membership and the user's own id. That the lobby is open is checked on
  the phone alone (`insertDrink` reads `is_active` first, the Lock Screen
  buttons do since B11), and so is the time (`DrinkTime.resolved`: not in
  the future, not before the lobby was made). An older or modified app
  can add drinks to last month's lobby, or one dated next week, which
  then is in every member's graph and in "Live BAC". B11 left the database
  rule "for S1"; S1 is done and no item took it up. `motions` already
  has it (`motions_insert_member` asks for `is_active`). It cannot simply
  be copied: "lobby closed" and "made it home" are still written as rows
  in `drinks` after the lobby has closed (B5), with 0 ml and 0 %. Fix as
  a migration file: replace the rule by one that asks, for a row with
  `volume_ml > 0`, also for an open lobby and for `consumed_at` between
  the lobby's `created_at` and a few minutes from now (phone clocks
  differ), and leaves rows with 0 ml as they are until B5 step 4 removes
  them. No app change: the app already answers a closed lobby before it
  sends, and a refused insert is shown as "Couldn't add the drink". Check
  against a local database built from `supabase/schema.sql` that a
  member's drink, the "lobby closed" row and a "made it home" after
  closing still pass. `needs-owner` only for applying the file. Found
  2026-12-14.
  **Fix written 2026-12-15:** the migration
  `20261215100000_drinks_insert_open_lobby_and_time.sql` (section 0), with
  ten minutes of room on both sides of the time. An owner applies it and
  then ticks this item; there is nothing left for the agent to do.
- [ ] **S14 `needs-owner` (first step done): the BAC that every phone uploads is read by nobody, and
  each upload makes an old map position look fresh.**
  `syncCurrentUserBACIfNeeded` writes the user's BAC to
  `member_state.bac_estimate` every five minutes and after every drink
  added, changed or deleted (`upsertMemberBAC`). Nothing reads that
  column: every phone works the BAC out from the drinks, and the only
  read of `member_state` asks for `user_id,lat,lng,updated_at`. Two
  things follow. The write also sets `updated_at`, and that same column
  is the age of the member's position: the map shows a pin while it is
  under five minutes old, and the database clears positions by it
  (`clear_stale_member_locations`). So when a position was left in the
  row (location switched off in iOS Settings, "Allow Once" run out, or
  the clearing on switch-off failed without signal; it is a `try?`),
  each drink logged puts the member back on everyone's map at the old
  place for five minutes and pushes the server's clearing back. And each
  member's level of drunkenness is kept on the server, readable by the
  lobby, for no purpose. First step, no decision needed: stop sending
  `updated_at` with the BAC write, so only a position write says "this
  position is fresh" (`MemberStateRequestTests` then expects three
  fields). Second step `needs-owner`: stop uploading the BAC at all,
  unless something on the server is planned to use it. Found 2026-12-08.
  - [x] First step (2026-12-09): the BAC write no longer carries
    `updated_at`, so it cannot make an old position look fresh.
  - [ ] Second step, owner decides: keep uploading the BAC or stop.
- [x] **S15: a profile photo whose save failed stays in the public
  bucket for good.** `ProfileSetupView.saveProfile` first uploads the
  chosen photo under a new name (`ProfilePhotoPath.newPath`, one name per
  second) and then writes the profile row. When that second request
  fails (connection drops, server error), the screen says "Couldn't save
  your profile" and returns; the file just uploaded is left in
  `profile_pics`, and no profile points at it. The chosen photo is still
  selected, so every further tap on "Save" uploads it again under
  another name. When a save finally works, only the photo the profile
  pointed at before is deleted (`ProfilePhotoPath.replacedPath`); the
  ones from the failed tries are never named again by anything. The
  bucket is public (S9), so each of them can be fetched by its link for
  as long as it exists, and the user has no way to remove them. Fix in
  the app: when the profile write fails after an upload in the same
  call, delete that file again (`removeProfileImage`, best effort), or
  keep its path and use it for the next try instead of uploading again.
  "Which file to delete after a failed save" as a small tested function
  next to `replacedPath` (never the file the profile still points at:
  the upload can fall back to the old name, `legacyPath`, which then is
  the saved photo). `saveProfile` is changed by the open pull request
  for B35 (#141); do this after it is merged. For S7 (deleting an
  account), note that a user's folder can hold more than one file.
  Found 2026-12-13.
- [x] **S16: a position can be written into a lobby while its member is
  leaving it.** `LobbyView.leaveLobby` sends the four deletes
  (`drinks`, `member_state`, `lobby_member_bac_params`,
  `lobby_members`) while location sharing is still running; sharing is
  stopped only afterwards, when the screen goes away (`onDisappear`
  calls `endLocationSharing`). A new position in those seconds (the
  member is walking, or the re-send of `LocationResend` is due) goes
  through `upsertMemberLocation`, which is an upsert: it creates the
  `member_state` row again, with coordinates, after it was deleted. The
  database allows that (`member_state_insert_self` while the membership
  row is still there, `ms_insert_self` (S11) also after it). Usually
  the clearing in `endLocationSharing` then empties the coordinates
  again, but the two requests can arrive in the other order; then the
  position of someone who has left stays in the lobby, is drawn on the
  other members' maps under the name "Member" (`fetchMemberLocations`
  falls back to that name for a row without a membership) until it is
  five minutes old, and is stored until the clean-up of S5 removes it
  (after an hour). In
  every case a `member_state` row is left behind in a lobby the user is
  no longer in. The window is a few seconds, and it only matters once
  "Leave Lobby" really deletes (B27). "Delete Lobby" has the same order
  but removes all rows with the lobby. Fix in the app: stop the updates
  and set `hasEndedLocationSharing` before the first delete request
  (`handleOwnLocationUpdate` already refuses then), and start them
  again with `refreshLocationTrackingState` when leaving failed. "May a
  position still be uploaded" is already one `guard`; put "leaving" into
  it as a tested function. `endLocationSharing` and the lines around it
  are changed by the open pull request for B36 (#142); do this after it
  is merged. Found 2026-12-13.
- [x] **S18 (done 2026-12-19): a profile photo can be replaced but never taken down.**
  `ProfileSetupView` offers "Tap the picture to change it" and, for a
  photo that was chosen and not saved yet, "Keep my current picture"
  (`ProfilePhotoChoice.removeTitle`); nothing on the screen removes
  the saved one. The bucket is public (S9), so the picture stays
  fetchable by its link, and on every member's "Live BAC" list and
  map, until another picture takes its place. The save could not
  remove it either: `saveProfile` upserts a `UserProfile`, and Swift's
  generated encoding leaves an empty `profilePicPath` out of the
  request, so the column keeps its value. Fix in the app: with a saved
  photo and none newly chosen, a "Remove my picture" line under the
  avatar; "Save" then writes `profile_pic_path` as an explicit null
  and deletes the file afterwards (`removeProfileImage`, best effort,
  as for a replaced photo; whether the bucket's rules allow the delete
  is not in the repo, see S9). "What is written and which file goes"
  as a small tested function next to `ProfilePhotoPath.replacedPath`,
  with a test that the request really carries the null. The hub and
  the lobby already draw the placeholder for an empty path. Found
  2026-12-18.
- [ ] **S19 `needs-owner`: the Lock Screen buttons' sign-in token lies
  in a plain settings file.** While "Widget quick add" is on,
  `LobbyQuickAddStore.saveContext` writes the whole
  `LobbyQuickAddContext`, with the user's `accessToken`, as JSON into
  the app group's `UserDefaults`
  (`LobbyLiveActivityService.updateContext`), because the widget has
  to send requests as the user. That file is not encrypted beyond the
  phone's own lock and is part of a backup of the phone; the place iOS
  has for such a value is the Keychain. The risk is small: the token
  is good for an hour at most, the refresh token is not stored there,
  and the context is removed at sign-out and when the lobby closes
  (S8, B37). Doing it properly means a Keychain group shared by app
  and widget, which is a new entitlement (`keychain-access-groups`)
  for both targets, and the rules keep entitlements with the owners.
  Owner: decide whether it is worth it; if so, open an `agent-queue`
  issue that allows the entitlement, and the agent moves the token
  (readable after the first unlock, so the buttons work on a locked
  phone) and leaves the rest of the context where it is. Found
  2026-12-18.
- [ ] **S20 (step 1 done 2026-12-24): an invite code is a short word the host makes up, and
  codes can be tried without limit.** "Make Lobby" takes any code of
  four characters or more (`MakeLobbyView.canSubmit`), typed by the
  host, so open lobbies are called "beer", "party" or "1234". Joining
  asks the database for the open lobby with the typed code
  (`LobbyBackendService.joinLobby`), as often as someone likes, and
  the `join_lobby` function written for S11 counts no attempts either.
  Today that hardly matters, because S11 lets a modified client in
  without any code. Once S11 step 2 is applied, the code is the only
  thing between a stranger with an account and what members read:
  live positions, drinks and the body values behind the BAC. Whoever
  gets in is not announced; a new name just appears in the lists
  within two minutes, under a nickname of their choosing. Fix in
  steps. Step 1, app only: "Make Lobby" opens with a code already
  filled in, six characters drawn by `SystemRandomNumberGenerator`
  from letters and digits that cannot be mistaken for each other (no
  0/O, 1/I/L), made by a small tested function; the host can still
  type their own, and the footer says that a code nobody can guess
  keeps strangers out. Step 2, a migration file, `needs-owner` to
  apply: `join_lobby` notes failed attempts per user in a small table
  and refuses further ones for a while after, say, ten in an hour.
  Step 3 (after B5 step 4, when `lobby_events` is the only place for
  events): a "joined" event, so that the banner says "... joined the
  lobby." on the other phones. Found 2026-12-20.
  Step 1 done 2026-12-24: `InviteCodeSuggestion`; "Make Lobby" opens
  with a drawn code. Steps 2 and 3 are open.

## 2. Bugs

- [x] **B1: token refresh probably throws the user out of the lobby.**
  `AuthViewModel.refreshProfileState` sets `profileState = .unknown` on every auth
  event, including the hourly token refresh. `RootView` swaps to a spinner, which
  tears down `PreLobbyView` and the lobby pushed on top of it. Keep `.complete`
  while re-checking. Needs a device check. Done 2026-11-13; device check
  still open.
- [x] **B2: a failed profile check sends existing users to profile setup.** Any
  error, offline included, is treated as "no profile". Distinguish "no row" from
  "request failed". Done 2026-11-16; device check still open.
- [x] **B3: people who join later do not appear.** `members` is loaded once; the
  30-second refresh only fetches drinks. New members (and their drinks) show up only
  after pull-to-refresh, and motion tallies use the stale count. Done 2026-11-13.
- [x] **B4: Lock Screen quick-add stops working after about an hour.** The access
  token is copied into the app group once when the lobby loads and never refreshed,
  so it expires. Refresh it on the live timer and on auth events. Done 2026-11-14
  while the lobby screen is open; a phone locked for over an hour still needs an
  owner decision (see `docs/agent/log/2026-11-14-refresh-lockscreen-token.md`).
- [ ] **B5: system events are stored as fake drinks.** "Made it home", "lobby
  closed" and "motion due" are rows in `drinks` with magic name prefixes; any member
  can forge them and a real drink name starting with `__home__:` vanishes. Move to a
  `lobby_events` table (migration + client, split over several PRs).
  - [x] Step 1, 2026-11-15: the table and its rules, as
    `supabase/migrations/20261115110000_create_lobby_events.sql`.
  - [x] Step 2: apply that file in the Supabase SQL editor, then
    `20261125110000_allow_made_it_home_after_closing.sql` (U12, merged
    2026-11-25). Applied by an owner 2026-11-26.
  - [x] Step 3a, 2026-11-27: the app writes each event to `lobby_events` as
    well as the old prefixed row (`LobbyEventRequest`). Nothing reads the
    table yet.
  - [x] Step 3b, 2026-11-28: the app reads `lobby_events`, and still reads the
    old prefixed rows so phones on the old version keep working
    (`LobbyEventFeed` makes one list of the two, without doubles).
  - [x] Step 3c, 2026-12-06: found that no row can be added to
    `lobby_events` at all. The insert rule of
    `20261125110000_allow_made_it_home_after_closing.sql` reads its own
    table, and Postgres refuses every insert with "infinite recursion
    detected in policy"; the table is empty and the app has been running on
    the old prefixed rows alone. Fix written as
    `supabase/migrations/20261206100000_fix_lobby_events_insert_rule.sql`
    (section 0); an owner applies it. Step 4 must wait until that is done
    and rows have been seen to arrive.
  - [ ] Step 4 (after step 3 has shipped): stop reading the prefixed rows and
    delete them (migration).
- [x] **B6: a decimal comma is rejected.** `LobbyView` parses volume and ABV with
  `Double(text)` (add form and edit sheet), and `ProfileSetupView` does the same
  for weight. The decimal keypad shows a comma in most European regions, and
  `Double("4,7")` is nil, so "Add Drink" and "Save" stay disabled with no
  explanation. Parse both separators in one shared helper, with unit tests. Found
  2026-11-17.
- [x] **B7: other members' edited and deleted drinks never arrive, and some new
  ones are missed.** The 30-second refresh asks only for drinks with `consumed_at`
  later than the newest one already shown (`fetchNewDrinks`). An edit or a delete
  changes no such row, so every other phone keeps the old drink in its BAC and
  graph until pull-to-refresh. `consumed_at` is also the adding phone's own clock,
  so a drink from a phone whose clock is behind falls before the cursor and is
  skipped. Reload the full drink list on a slower cycle (or compare ids), with the
  merge as a tested pure function. Found 2026-11-17.
- [x] **B8: two members with the same nickname share one line on the graph.** The
  chart groups and colours by `point.nickname`, and `latestPointByMember` is keyed
  by nickname; nothing stops two members from choosing the same one. Their points
  are drawn as a single zig-zag line with one label. Key the series by user id and
  keep the nickname for the label only. Found 2026-11-17.
- [x] **B9: drink input has no upper limits.** Volume only has to be above 0 and
  ABV only 0 or more, so a slip such as ABV 400 or 33000 ml is saved, produces an
  absurd BAC and is synced to the whole lobby. Reject ABV above 100 and volume
  above a sane maximum (for example 2000 ml) in the add form, the edit sheet and
  `updateDrink`, with a short message; add a check constraint as a migration file
  once S1 is done. Found 2026-11-17.
- [x] **B9b (after S1): database check constraint for drink volume and ABV.**
  Split out of B9, whose app-side limits are in the pull request of 2026-11-18.
  A migration file adding `check (volume_ml >= 0 and volume_ml <= 2000 and abv >= 0
  and abv <= 100)` to `drinks` (system-event rows use 0 and 0), so a modified
  client cannot save absurd values either.
- [x] **B10: a failed "Make Lobby" leaves a half-made lobby behind.**
  `MakeLobbyView.createLobby` sends four separate requests: insert into `lobbies`,
  then `lobby_members`, `member_state` and the BAC parameters. If the second one
  fails (connection drops), the lobby row exists with no members: it appears in
  nobody's list, and trying again says "That invite code is already in use". Move
  the steps into one function on `LobbyBackendService` that deletes the lobby row
  again when a later step fails, with the order of steps unit-tested; the proper
  fix is a single `create_lobby` database function after S1. Found 2026-11-18.
  Done 2026-11-19 in the app; the database function still waits for S1.
- [x] **B11: Lock Screen quick-add still adds drinks after the lobby is closed.**
  The app's `insertDrink` refuses when the lobby is closed, but the widget's
  `QuickAddDrinkIntent` posts straight to `drinks` with no such check. The Live
  Activity is ended only if this phone has the lobby screen open when the lobby
  closes (`refreshLobbyActivityStatus`), so a locked phone keeps its buttons and
  its drinks land in a closed lobby (also after the 24-hour auto-close). In the
  intent, read `lobbies.is_active` first; when closed, end the activity and say
  so. A database rule belongs with S1. Found 2026-11-18. Done 2026-11-19 in the
  widget; the database rule still waits for S1.
- [x] **B12: location sharing does not start the first time permission is
  given.** `LocationTrackingService.startTracking` only asks for permission when
  the status is "not determined" and returns without setting `isTracking`. When
  the user then taps "Allow", `locationManagerDidChangeAuthorization` starts
  updates only if `isTracking` is true, so nothing starts. The toggle is on but no
  pin appears until the user switches it off and on, or leaves the lobby and comes
  back. Remember that tracking was asked for and start it when permission arrives;
  put the decision ("ask", "start", "stop" for each permission status) in a small
  tested function. When permission is refused the toggle also stays on with no
  explanation: show one line pointing to Settings. Found 2026-11-20. Done
  2026-11-21; device check still open.
- [x] **B13: one failed refresh empties "Your Lobbies".**
  `PreLobbyView.loadMemberLobbies` sets `memberLobbies = []` in its `catch`, so a
  single failed request (no signal in a bar) replaces the list with only an error
  line and there is no way to get into a lobby until the screen appears again.
  Keep the list that is already shown when a reload fails, and add
  pull-to-refresh to the screen (the lobby screen has it, this one does not).
  The sort order (open lobbies first, then newest) can move into a small tested
  function at the same time. Found 2026-11-20. Done 2026-11-21.
- [x] **B14: a changed profile photo keeps showing the old one.** The photo is
  always uploaded to the same path, `<user id>/avatar.jpg`, with `upsert`, so its
  public link never changes. `AsyncImage` and the storage CDN cache by link, so
  the user and the other lobby members go on seeing the old photo, often for
  hours. Upload under a new name each time (for example
  `avatar-<timestamp>.jpg`), save that path in `profiles.profile_pic_path`, and
  remove the previous file afterwards (best effort). The path naming should be a
  small tested function. Whether the app is allowed to delete the old file
  depends on the bucket's rules, which are not in the repo (S1). Found
  2026-11-20. Done 2026-11-21; whether the old file is really removed needs a
  check in the Supabase storage browser.
- [x] **B15: everyone's BAC is worked out with the same body values, whatever
  their weight and gender.** `ensureCurrentUserBACParams` in
  `LobbyBackendService` asks for `id,weight,age,gender` and decodes the answer as
  `UserProfile`. That type also requires `share_location_foreground` and
  `share_location_background`, which are not in the answer, so decoding always
  fails and the `catch` saves the fallback (body water 40, elimination 0.14) for
  every member. A 60 kg woman and a 100 kg man get the same BAC from the same
  drinks. Decode into a small type with only the four fields, and move
  `deriveBACParametersFromProfile` into a plain tested function (with a test that
  decodes exactly the JSON the query returns). Rows already saved in
  `lobby_member_bac_params` keep the fallback because a row is only written when
  none exists: also rewrite the user's own row when it differs from the derived
  values, which makes a changed weight count in lobbies joined earlier too. Found
  2026-11-22.
- [x] **B16: a member who stays in one place disappears from the map after five
  minutes.** `LocationTrackingService` reports a position only after 25 metres of
  movement (`distanceFilter = 25`), and the position is uploaded only then.
  `LobbyView.visibleLocationRows` hides every pin older than five minutes. A
  friend sitting in the bar, the usual case, is therefore gone from the map
  until they walk. While sharing is on, upload the last known position again
  when the last upload is more than about two minutes old (the 20-second
  location timer can do it); put the "is it time to send again" decision in a
  small tested function. Found 2026-11-22.
- [x] **B17: a motion "in 5 min" is announced up to five minutes late.** Voting
  always stays open for 10 minutes (`votingClosesAt: now + 10 min` in
  `createMotion`), but the delay picker starts at 5 minutes. If one member does
  not vote, the motion is decided only after 10 minutes, and "Motion time: Head
  towards ..." is shown then, five minutes after the time everyone agreed on.
  Close voting at the motion's own time when that is earlier than 10 minutes, as
  a small tested function, and say the same in the "Voting closes ..." line. The
  database function `close_expired_motions` only reads `voting_closes_at`, so it
  needs no change. Found 2026-11-22.
- [x] **B18: the widget's custom button probably gets an empty name.**
  `LobbyView.addManualDrink` adds the drink first and builds the custom button
  afterwards from the form's name, but `addDrink` has already emptied the form by
  then. The button is saved with the right volume and ABV and the name "", so
  the "Custom button:" line shows no name and a drink added with it from the
  Lock Screen has an empty name in the drink history. Read the name once before
  adding the drink; build the preset in a small tested function that refuses an
  empty name. Check on a device first (add a manual drink with "Use as widget
  custom button" on, then look at the "Custom button:" line). Found 2026-11-22.
- [x] **B19: the graph of a past lobby runs all the way to today.**
  `BACCalculator.snapshot` simulates every member from the lobby's first drink
  up to the current time, also when the lobby closed days ago
  (`loadLobbyAnalytics` sets `now = Date()` for a closed lobby too). Opening
  last week's lobby from "Your Lobbies" shows a graph one week wide with the
  whole evening squeezed into its left edge, and "2h" and "5h" show only flat
  lines at zero. The work also grows with the lobby's age (one step per ten
  minutes, per member, per drink) and is redone on the main thread every 30
  seconds. End the graph where it stops changing: the time of the last drink
  plus the time until everyone is back at zero, never later than now. Put that
  end time in a small tested function. Found 2026-11-24.
- [x] **B20: a lobby the host deleted stays open on everyone else's phone.**
  When the creator taps "Delete Lobby", the other members' lobby screens are not
  told. `refreshLobbyActivityStatus` gets `lobbyNotFound` and ignores it as a
  passing failure, so the screen keeps saying "Status: Active"; the member list
  can then empty ("No members found in this lobby.") and every "Add Drink"
  fails with "Lobby not found." The Lock Screen buttons are worse off: the widget's
  check reads an empty answer as "unknown" (`LobbyOpenState.from`), tries the
  drink anyway and says "Please try again." every time. Treat "the lobby row is
  gone" as its own case: in the app, end quick add and location sharing, say
  "This lobby was deleted by its host." and go back to the hub; in the widget,
  end the Live Activity as for a closed lobby. The decision ("open", "closed",
  "gone", "unknown") extends the tested `LobbyOpenState`. Found 2026-11-24.
- [x] **B21: a member's changed body values or nickname never reach the other
  phones.** `refreshMembersIfNeeded` reloads the member list and the BAC values
  only when the set of member ids changes (`LobbyRoster.needsReload`). Since B15
  a member's values in `lobby_member_bac_params` are rewritten when their
  profile weight changes, and a member who joins again with the invite code
  gets a new nickname, but the set of ids stays the same, so everybody else
  keeps calculating that member's BAC with the old values (and shows the old
  name) until they pull to refresh. The same happens when a phone polls in the
  moment between a new member's `lobby_members` row and their BAC row: it then
  uses the fallback values for that member for the rest of the night. Reload
  the roster on a slow cycle as well (the two-minute drink reload can do it),
  and at once when a shown member has no BAC values; keep "does the roster
  differ" as a tested function that also compares nicknames and values. Found
  2026-11-24.
- [x] **B22: the Lock Screen vote buttons stay after voting, and still vote
  when the motion is over.** `CastMotionVoteIntent` sends the vote and says
  "Aye vote submitted.", but changes neither the saved quick-add context nor
  the Live Activity, so "Aye" and "Neigh" stay on the Lock Screen. A second tap
  silently changes the vote (the vote is an upsert). On a locked phone the
  buttons also stay after the motion has been decided, because only an open
  lobby screen updates them (`syncLiveActivityContext`), and a tap then writes
  a vote for a closed motion and still says "submitted". After a successful
  vote, save `shouldShowMotionVote = false` in the context and update the
  activity's content state; before voting, read the motion's `status` (one
  request, as `lobbyOpenState` does for drinks) and say "Voting on this motion
  is over." when it is closed. The reading of that answer should be a small
  tested function next to `LobbyOpenState`. Found 2026-11-25.
- [x] **B23: the profile accepts any weight and age.** `ProfileSetupView`
  only checks weight > 0 and age > 0. A slip such as 750 instead of 75 kg is
  saved, and since B15 it is really used: that member's BAC comes out about
  ten times too low on every phone in the lobby (the maths has a floor of 40
  kg but no ceiling). Age 400 is accepted as well. Reject weights outside
  about 30 to 300 kg (in the unit shown) and ages above 120, with a short line
  under the field, as a small tested function like `DrinkInputLimits`.
  Whether there should be a minimum age (the legal drinking age differs by
  country) is an owner decision and not part of this item. Found 2026-11-25.
- [x] **B24: background failures put an error on the screen every few
  minutes.** `syncCurrentUserBACIfNeeded` writes "Couldn't update your BAC for
  the lobby ..." into the status line when the five-minute background write
  fails, and tries again (and fails again) every five minutes while the phone
  has no signal. `handleOwnLocationUpdate` does the same with "Couldn't share
  your location" on every position update while walking without signal. Both
  overwrite whatever the user just did ("Added Beer.") with a message they
  cannot act on; with the status banner of #51 it pops up at the bottom of
  the screen again and again. Keep these messages for actions the user
  started (adding a drink, switching sharing on) and stay silent for the timed
  and automatic ones; the "report or stay silent" decision can be a small
  tested function. Found 2026-11-25.
- [x] **B25: names can be any length.** Done 2026-11-28 in the app
  (`NameLimits`); database limits for the other three names are still open.
  The nickname ("Join Lobby", "Make
  Lobby"), the lobby name, a drink's name and a motion's destination are only
  checked for not being empty. A long nickname (a pasted sentence, or a joke)
  is shown to everyone: it is cut off in "Live BAC", pushes the labels at the
  right edge of the graph out of their 90-point margin, and is repeated in
  every "... is safely at the fortress of dreams." line; a long lobby name
  does the same to the Lock Screen activity. Limit them where they are typed
  and again in `LobbyBackendService` (for example nickname 24, lobby name 40,
  drink name 40, motion destination 60 characters, counted after trimming),
  with one small tested function that trims and checks. Database limits can
  follow with S1. Found 2026-11-26. The database already refuses a nickname
  of 30 characters or more (`lobby_members_nickname_check`), so joining with
  one fails today with a general error; keep the app's limit below 30.
- [x] **B26: "Made it home" can be sent again and again.** The button is only
  off while one send is running. Every further tap writes another row, and
  every phone in the lobby shows "... is safely at the fortress of dreams."
  again in its status banner. The app already reads these rows
  (`LobbySystemEvent`), so it knows whether the current user has sent one in
  this lobby: turn the button into a plain "You made it home" line after the
  first one (kept across leaving and reopening the screen), with the "has
  this user already sent it" check as a tested function. Touches the same
  button as S10; do them on different days or in one pull request. Found
  2026-11-26. Done 2026-11-28 in the app (`MadeItHomeOnce`); the database
  still accepts a second one from a modified client.
- [ ] **B27: "Leave Lobby", "Edit Drink" and deleting a drink most likely do
  nothing.** The database has no DELETE rule for `drinks`, `lobby_members`,
  `member_state` and `lobby_member_bac_params`, and no UPDATE rule for
  `drinks` (see the list in `supabase/schema.sql`, section 6). Without a rule
  such a request is not refused with an error: it changes no rows.
  **Fix written 2026-11-29, `needs-owner` from here:** the migration
  `20261129110000_leave_lobby_and_own_drink_rules.sql` (section 0). An owner
  applies it, tries the three actions on a phone and then ticks this item;
  there is nothing left for the agent to do.
  `leaveLobby` therefore reports success and the screen closes, but the
  membership and the drinks are still there and the lobby is back in "Your
  Lobbies" at the next reload. `updateDrink` and `deleteDrink` get no row
  back and say the 15 minutes are over, whenever they are tried. ("Delete
  Lobby" works: the `lobbies` row may be deleted by its creator and
  everything else goes with it through the foreign keys.) Check on a phone
  first. Fix as a migration file: delete rules for a user's own rows in
  those four tables, and an update rule for a user's own drinks, both for
  drinks limited to the last 15 minutes as the app intends; when a member
  leaves, their votes on open motions should go too. Found 2026-11-26.
- [x] **B30: location sharing probably stops for good once a member has
  sat still for a while.** `LocationTrackingService` sets
  `pausesLocationUpdatesAutomatically = true` and no activity type. With
  that setting iOS may pause the updates when the phone has not moved for
  some time (a table in a bar, the usual case), and Apple's documentation
  says it does not start them again by itself: the app has to, and this app
  never does (there is no `locationManagerDidPauseLocationUpdates`, and
  `startUpdatingLocation` is only called when sharing is switched on).
  With the app in the background that is the end of sharing for the night:
  nothing runs any more, the pin disappears after five minutes, and the
  walk home, which is what friends want to follow, is never shown. If the
  pause also comes while the lobby screen is open, it is worse in another
  way: the two-minute re-send of B16 keeps uploading the last position
  from the bar with a fresh time, so the map shows the member "live" at
  the bar while they are walking. Set
  `pausesLocationUpdatesAutomatically = false` (the 25-metre filter already
  keeps the number of updates and uploads low) and note the battery cost
  in the pull request; if a pause is still wanted, implement
  `locationManagerDidPauseLocationUpdates` and stop the re-send while
  paused. The re-send should in any case stop repeating a position that is
  older than, say, 15 minutes (`LocationResend`, tested). Needs a check on
  a device over an evening; CI cannot show it. Found 2026-12-01. Done
  2026-12-04 (no pause any more); device check over an evening still
  open. The 15-minute limit on the re-send was left out on purpose: see
  `docs/agent/log/2026-12-04-location-no-pause.md`.
- [x] **B31: a photo from the camera is uploaded three times too wide,
  and is often refused as "too large".** `ProfileImageService.resize`
  makes the photo at most 720 wide, but draws it with
  `UIGraphicsImageRenderer(size:)`, which uses the screen's scale (3 on
  current iPhones): a 4032 x 3024 camera photo comes out 2160 x 1620
  pixels, nine times the data meant. `normalizeForUpload` then lowers the
  JPEG quality in four steps down to 0.46 and gives up if the file is
  still above 300 KB, with "Image is too large. Please pick a smaller
  photo.", which a detailed photo of that size often is; the user cannot
  pick a "smaller" one. Photos that do pass are uploaded, and loaded by
  every phone in the lobby for each pin and each line of "Live BAC", at
  nine times the size needed. Draw at scale 1, with a test that a
  4000 x 3000 photo comes out at most 720 pixels on its longest side and
  under the limit. Found and done 2026-12-08; a check with a real camera
  photo on a phone is still open.
- [x] **B28: a drink with half a millilitre or 100 % cannot be saved.**
  `drinks.volume_ml` is an `integer` column and `abv` is `numeric(4,2)`
  (at most 99.99). The app sends both as decimals: "Add Drink" with 33.5 ml,
  or with ABV 100 (which `DrinkInputLimits` allows), is refused by the
  database and the user sees "Couldn't add the drink". Round the volume to
  whole millilitres before sending and when reading the form, and cap ABV at
  99.99 (or widen the columns in the migration of B9b). Found 2026-11-26.
  Done 2026-11-29 in the app (`DrinkAmounts`); the columns stay as they are.
- [ ] **B29: after 24 hours a lobby is closed on some phones and open on
  others.** `fetchLobbyMetaAndApplyExpiry` in `LobbyBackendService` treats a
  lobby older than 24 hours as closed and tries to write `is_active =
  false`. Only the host may write that column
  (`creator_can_update_own_lobby_is_active`), so on a guest's phone the
  write changes nothing, the error is swallowed (`try?`) and the screen
  says "closed" anyway. Until the host happens to open the lobby, the
  database still calls it open: the hub shows it as "ACTIVE" with its
  member count, the database still accepts drinks and motions from an older
  or modified app, and the guest sees "closed" inside and "ACTIVE" outside.
  When the host does open it, no closing note is written (neither the
  prefixed row nor `lobby_events`), so no phone knows a closing time: the
  five hours of "Made it home" and live updates after closing (U12) never
  start, and nobody sees "lobby closed". Fix in two parts. App: one tested
  function for "this lobby has run out" (`created_at` plus 24 hours) that
  also gives that moment as the closing time when there is no note, used by
  the lobby screen, the hub row and `MadeItHomeWindow`. Database (migration
  file): a function that closes lobbies older than 24 hours and writes
  their `lobby_closed` event, run by pg_cron like
  `clear_stale_member_locations` (an owner schedules it). Found 2026-11-30.
  - [x] App, 2026-12-04: `LobbyExpiry` (tested) decides "run out" and gives
    that moment as the closing time when there is no note; used by the
    lobby screen, the hub row and, through the closing time, by
    `MadeItHomeWindow`.
  - [x] Database, 2026-12-06: written as
    `supabase/migrations/20261206110000_close_run_out_lobbies.sql`
    (section 0); `needs-owner` from here, an owner applies it and
    schedules the job.
- [x] **B32: when voting time is over, the vote buttons stay and every tap
  fails.** A motion whose `voting_closes_at` has passed keeps `status =
  'active'` until some phone with the lobby screen open asks the database to
  close it (`close_expired_motions`; no scheduled job does). The database
  already refuses a vote then: both vote rules demand `voting_closes_at >
  now()`. But the Lock Screen only reads `status` (`MotionVotingState.from`,
  B22), finds "active", sends the vote and answers "Couldn't send your vote.
  Please try again." on every tap, for as long as all phones stay locked. In
  the app the "Aye" and "Neigh" buttons of `ActiveMotionSection` are only
  off while a vote is being sent, so for up to 30 seconds after closing time
  a tap gives "Couldn't submit your vote", and the line "Voting closes ..."
  starts counting upwards. Read `status,voting_closes_at` on the Lock Screen
  and let `MotionVotingState` answer "over" when the time has passed (it
  then hides the buttons and says "Voting on this motion is over."); in the
  app, switch the two buttons off and say "Voting is over. Counting..." from
  that moment. Both decisions are small tested functions
  (`MotionVotingStateTests` exists). Found 2026-12-08.
- [x] **B33: adding a drink can make this phone miss a friend's "Made it
  home".** The 30-second refresh asks for rows newer than `lastDrinkCursor`.
  After the user's own "Add Drink", `addDrink` sets that cursor to the
  newest drink shown, which is the one just added. A "Made it home", "lobby
  closed" or "motion due" row that another phone wrote in the seconds
  between this phone's last refresh and its own drink is then older than the
  cursor and is never asked for. The two-minute full reload does fetch it,
  but throws the system rows away (`fetched.filter { !isSystemEvent($0) }`)
  without announcing them. So Ben, who logs a beer ten seconds after Anna
  sent "Made it home", never sees her message. Today these prefixed rows are
  the only way events travel (`lobby_events` takes no rows until B5 step 3c
  is applied); afterwards the gap remains for events from phones on older
  versions. Fix: in `reloadAllDrinksIfNeeded`, hand the fetched system rows
  to `announceNewSystemNotices` (`LobbyEventFeed.merge` already drops what
  was seen before, so nothing is said twice), and do not move the cursor
  forward on an own insert; "the cursor after an own drink" as a small
  tested function. Found 2026-12-08.
- [x] **B42: pulling down to refresh in a lobby most likely fails half
  way with "Couldn't load the lobby".** `LobbyView` runs
  `loadLobbyAnalytics` directly in `.refreshable`. SwiftUI may cancel the
  task of a refresh when the view is drawn again, and the requests in it
  then fail as cancelled; this load changes the screen's state at its
  first line (`isLoadingAnalytics = true`) and again after every step.
  The hub had this and wraps its reload in a task of its own
  (`PreLobbyView`, "Own task: the reload changes view state, and SwiftUI
  can cancel the refresh task"); the lobby screen never got the same.
  When it happens the status line says "Couldn't load the lobby. Please
  try again." although the connection is fine, and whatever came after
  the cancelled step (BAC values, location setting, motions) keeps its
  old state. Pull-to-refresh is what several messages and comments point
  the user to ("manual refresh still reloads everything"). Fix: the same
  wrapping as in the hub, and let `UserFacingError` know a cancelled
  request (`CancellationError`, `URLError.cancelled`) so that callers can
  stay silent for it; "is this a cancellation" as a small tested
  function. Not reproduced: pull down in an open lobby a few times and
  watch the status line. Found 2026-12-14.
- [x] **B34: Lock Screen quick add says "activated" when nothing was
  started, and can show another lobby's name.** `LobbyLiveActivityService`
  starts the activity with `try?` and never asks
  `ActivityAuthorizationInfo().areActivitiesEnabled`, and
  `setQuickAddWidgetEnabled` always ends with "Widget quick add activated."
  With Live Activities switched off for the app in Settings, the switch goes
  on, the message says "activated" and the Lock Screen stays empty. Second:
  when an activity exists, it is reused whatever lobby it was made for
  (`activities.first`); its lobby name cannot change, so after switching
  quick add on in lobby B the Lock Screen still says "A" while the buttons
  add drinks to B. Third: closing, leaving or deleting lobby A calls
  `endContext()` without looking whose buttons they are and removes B's
  (only `handleLobbyGone` checks). Fix: ask whether activities are allowed
  and, if not, put the switch back and say where to allow them; end an
  activity of another lobby and start a new one; give the other
  `endContext()` calls the check that `handleLobbyGone` has. "Reuse, replace
  or refuse" as a small tested function. Needs a device; CI cannot show the
  Lock Screen. Found 2026-12-08.
- [x] **B35 (done 2026-12-11): saving the profile after it failed to load wipes the photo
  and the sharing switches.** `ProfileSetupView.loadExistingProfileIfAvailable`
  answers a failed request on "Edit Profile" with "Could not load profile.
  You can still create one now." and leaves the form empty: no weight, no
  age, "Male", both sharing switches off, no photo. `saveProfile` then
  upserts exactly that. A user who opens "Edit Profile" in a bad spot,
  types weight and age again and saves has lost the photo (the row's
  `profile_pic_path` becomes null; the file stays in storage with nothing
  pointing at it, see S9), has location sharing switched off and may have
  another gender saved, with no word about any of it. Fix: when editing
  and the load failed, keep "Save Profile" off and offer "Try again"
  (the load is one function); only first-time setup may save a form that
  was never filled from the server. "May this form be saved" as a small
  tested function (editing or not, loaded or not). Found 2026-12-10.
- [x] **B36 (done 2026-12-11): one failed request switches location sharing off and takes
  the member off the map.** `LobbyBackendService.fetchLocationSharingSettings`
  reads the profile and answers any failure with "foreground off,
  background off". `LobbyView.loadLocationExperience` runs at every load
  of the lobby screen, also on pull-to-refresh, and takes that answer as
  the user's setting: both switches go off, tracking stops and
  `refreshLocationTrackingState` clears the member's stored position.
  Nothing is said. So a pull-to-refresh with a weak signal late in the
  evening ends the sharing of someone who is walking home, and they have
  no reason to look at the switches again. If they then touch one switch,
  `updateLocationSharingPreference` saves the other one as off in the
  profile too. Fix: let the function throw (or return nil) when the
  request fails; on a failure keep the switches and the tracking as they
  are, and on the very first load say "Couldn't load your location
  setting" in the status line and leave the stored position alone.
  "Which settings to use after a load" (loaded, failed with earlier
  ones, failed without) as a small tested function. Found 2026-12-10.
- [x] **B37 (done 2026-12-11): a lobby found closed from the Lock Screen keeps the saved
  sign-in.** `QuickAddDrinkIntent.perform` ends the Live Activity when the
  lobby turns out to be closed, but leaves the saved quick-add context in
  the app group; only the "deleted" case removes it
  (`LobbyQuickAddStore.removeContext`). The context holds the user's
  access token. It stays until the app next opens that lobby or the user
  signs out; the token itself runs out within the hour, so this is small.
  It also leaves `LobbyLiveActivityService.activeContext()` naming a lobby
  that has no buttons any more. Fix: remove the context in the closed case
  too (one line next to `endLiveActivity()` in
  `BeerPartyWidget/AppIntent.swift`), and move "what to do for each
  `LobbyOpenState`" (carry on, end, end and say which sentence) into a
  small tested function in `LockScreenQuickAdd.swift`, which both targets
  see. Wait until the pull request for B32 is merged: it changes the same
  file. Found 2026-12-10.
- [x] **B38: an invite code can be used once, for ever.** The table
  `lobbies` has the rule `lobbies_invite_code_key UNIQUE (invite_code)`
  (`supabase/schema.sql`, section 2): no two lobbies may have the same
  code, closed ones included. Friends who made a lobby with the code
  "beer" last Friday cannot use "beer" again this Friday; the host is
  told "That invite code is already in use. Pick a different one." When
  the old lobby with that code belongs to strangers it is worse: the
  app's own check (`lobbiesHolding`) cannot see a closed lobby of other
  people, finds nothing, and the insert is then refused by the database
  with a general "Couldn't create the lobby" and no word about the
  code. Every lobby ever made takes one more word away, for everybody.
  The index next to the rule, `ux_lobbies_invite_code_active` (unique
  among open lobbies only), shows what was meant. Fix in two parts.
  Migration file: drop `lobbies_invite_code_key` and keep the index.
  App: let `lobbiesHolding` ask for open lobbies only
  (`.eq("is_active", value: true)`, as `joinLobby` does), and answer a
  refused insert whose error is a unique violation (code 23505) with
  the "already in use" sentence; "is this a unique violation" as a
  small tested function. Until the migration of B29 is applied, a
  lobby older than 24 hours that its host has not opened since still
  counts as open and keeps its code. Check that `create_lobby` in
  `20261127120000_join_and_create_lobby_functions.sql` (S11) treats
  codes the same way. Found 2026-12-12.
- [x] **B39: without a connection the hub most likely says "Please sign
  in again", empties the list and hides "Sign Out".**
  `PreLobbyView.loadInitialData` asks for the session at every
  appearance of the hub and on pull-to-refresh. When the saved sign-in
  is more than an hour old, asking for the session means renewing it
  over the network, and that throws when there is no connection (the
  cellar bar). The `catch` then treats this as "not signed in": it sets
  `memberLobbies = []` (B13 keeps the list for a failed lobby request,
  but not for this one), removes the photo, and writes "Could not load
  session. Please sign in again." There is nowhere to sign in on this
  screen, and the "Sign Out" button is only drawn while
  `currentUserID` is known, so it disappears as well. The user is
  signed in the whole time; `AuthViewModel` decides that, and it shows
  the login screen when the session is really gone. Fix: on a failure
  keep `currentUserID`, the list and the photo as they are, and say
  "Couldn't load your lobbies. Check your connection and pull down to
  try again." (`UserFacingError`); take the user's id from
  `authVM.userId` so "Sign Out" and "Edit Profile" stay. "What the hub
  keeps after a failed load" as a small tested function. Not
  reproduced on a phone: try with flight mode, an hour after the last
  use. Found 2026-12-12.
- [x] **B40 (database part written 2026-12-16 as
  `20261216100000_one_open_motion_per_lobby.sql`, section 0, for an owner
  to apply; app part done 2026-12-17): two motions can be open at once, and one of them cannot be
  voted on.** "One active motion at a time" is only checked on the
  phone: `createMotion` in `LobbyView` looks at its own list, which is
  up to 30 seconds old, and the database has no such rule (the insert
  rule `motions_insert_member` only asks for membership of an open
  lobby; there is no unique index on `motions`). Two members who each
  propose a place within the same half minute both succeed. Every
  phone then shows only the newer one (`activeMotion` takes the newest
  open motion); the older one is in neither "Active Motion" nor "Past
  Motions" until its voting time is over, nobody can vote on it, and
  it fails with whatever votes it had. Its proposer saw "Motion opened
  for voting." Fix in two parts. Migration file: a unique index on
  `motions (lobby_id) where status = 'active'`, written so that it
  first closes all but the newest open motion of each lobby (otherwise
  the index cannot be built). App: answer the refused insert (unique
  violation, the function of B38) with "There is already an active
  motion." and reload the motions at once, so the other proposal
  appears. `needs-owner` only for applying the file. Found 2026-12-12.
- [x] **B41 (done 2026-12-16): "Motion time: Head towards ..." can be announced twice.**
  `notifyMotionArrivalIfNeeded` in `LobbyBackendService` first reads the
  motion, and when `notified_at` is empty it writes the time and adds
  the "motion due" note. The write itself only asks for `passed =
  true`, not for `notified_at` still being empty. Two phones whose
  30-second timers fall into the same second both read "empty", both
  write, and both add a note; every other phone then announces the
  motion twice (`LobbyEventFeed.merge` cannot pair two notes from the
  same source), the second time over whatever the user was doing. The
  migration of S4 step 2 makes the database refuse the second write,
  but it is not applied yet and the app should not rely on it. Fix:
  add `.is("notified_at", value: nil)` to the update, so the database
  lets only the first phone through (the code already returns false
  when no row was changed), and let `LobbyEventFeed.merge` treat two
  "motion due" notes for the same motion as one, with a test. Found
  2026-12-12.
- [ ] **B43 `needs-owner` (first step done 2026-12-17: buttons that iOS
  has ended are replaced. Left: buttons the user swiped away, which
  needs a try on a phone first, see
  `docs/agent/log/2026-12-17-ended-lock-screen-buttons.md`. Q18 no
  longer has to wait): Lock Screen buttons that iOS has ended, or that the user
  swiped away, most likely never come back while the switch says
  "on".** iOS ends a Live Activity after eight hours (it then stays on
  the Lock Screen, no longer updated, for up to four more), and the
  user can swipe one away at any time. A lobby lasts up to 24 hours.
  `LobbyLiveActivityService.upsertActivity` takes every entry of
  `Activity.activities` as running: nothing in the app or the widget
  reads `activityState`. An ended activity of this lobby is therefore
  "brought up to date" (which does nothing) and no new one is started;
  the saved context stays, so "Widget quick add" is still on when the
  lobby is opened, with no buttons on the Lock Screen, and switching it
  off and on again does not help while the ended one is still listed.
  An activity that is no longer listed after a swipe is the opposite
  case: the next `syncLiveActivityContext` (every 30 seconds while the
  lobby screen is open) starts a new one, so buttons the user just
  removed are back within half a minute. Fix: give
  `QuickAddActivityPlan.plan` the state of each running activity next
  to its lobby id (a small enum of the plan's own, so the plan stays
  free of ActivityKit) and let it answer three ways, with tests: an
  active or stale one is brought up to date as today; one that iOS
  ended is ended for good (`dismissalPolicy: .immediate`) and a new one
  started; one the user dismissed means "switched off by the user", so
  the saved context is removed and the switch goes off with a line
  saying so. Try on a phone what `activities` really lists after a
  swipe before settling the third case. Found 2026-12-16.
- [ ] **B47: a second tap on a Lock Screen button adds a second
  drink.** `QuickAddDrinkIntent.perform` (`BeerPartyWidget/AppIntent.swift`)
  first asks whether the lobby is open (up to 6 seconds) and then sends
  the drink (up to 12 seconds). During that time the button looks as it
  did before the tap, and nothing keeps iOS from running the intent
  again: every tap is one more row in `drinks`. In the app the same
  buttons are switched off while a drink is on its way (`isSubmitting`,
  `QuickAddBar(isDisabled:)`); on the Lock Screen, where the user
  cannot see that the first tap was taken (U26), tapping again is the
  natural thing to do on a slow connection. The extra beer then counts
  in the user's BAC and on everybody's graph, and taking it out means
  unlocking, opening the lobby and deleting it within 15 minutes
  (which does not work at all until the file of B27 is applied). Fix:
  a small tested function, `QuickAddRepeat.isRepeat(last:preset:now:)`,
  in `LockScreenQuickAdd.swift` (shared by app and widget): the intent
  writes "this button, at this moment" into the app group's defaults
  before it sends anything, and a tap on the same button within a few
  seconds (five is enough for a double tap and too short for a real
  second drink) answers "<name> was just added." and sends nothing. A
  failed request takes the note away again, so that "try again" works
  at once. No database change. Found 2026-12-26.
- [x] **B44 (done 2026-12-17): a position that is far off, or minutes old, is put on
  the map as "here, now".** `LocationTrackingService`'s
  `didUpdateLocations` hands every position iOS delivers to
  `LobbyView.handleOwnLocationUpdate`, which uploads its coordinates
  with `Date()` as the time. Nothing looks at the position's own
  `horizontalAccuracy` or `timestamp`. The first position after
  sharing is switched on is often one iOS had kept from earlier (it
  can be minutes old and from another place), and indoors, where this
  app is mostly used, a position can be off by several hundred metres
  or more (mobile mast only); a negative accuracy means the position
  is not valid at all. Every member then sees the pin in the wrong
  street with a fresh time, and `LocationResend` keeps sending that
  same position for as long as the member sits still. Fix: one small
  tested function, "may this position be shared" (accuracy 0 or more
  and at most about 150 metres, not older than about two minutes),
  asked in `didUpdateLocations` before `lastLocation` is set and
  `onLocationUpdate` is called, so that neither the upload nor the
  re-send ever holds a refused position. A member whose phone only
  gets coarse positions then has no pin instead of a wrong one; say so
  in the pull request, and keep the limits as named constants the
  owners can change. Found 2026-12-16.
- [ ] **B45 `needs-owner` (step 1 written 2026-12-24 as
  `20261224100000_motion_times_by_database_only.sql`, to apply; step 2
  after that): the times of a motion come from the proposer's phone
  clock.** `LobbyBackendService.createMotion` works out `target_at` and
  `voting_closes_at` from `Date()` on the phone and sends them; only
  `created_at` is the database's (`now()`). The trigger
  `set_motion_timestamps` (`supabase/schema.sql`, section 4) fills the
  two in only when they are missing, and the rule `motions_insert_member`
  does not look at them. Everything after that reads them as true: the
  database refuses votes after `voting_closes_at` and decides the motion
  then, and "Motion time: Head towards ..." is said at `target_at`. With
  a clock that is ten minutes fast, voting stays open for twenty minutes
  and the lobby is sent off ten minutes late. With one that is slow,
  voting is shorter by as much; from ten minutes slow (or the chosen
  delay, when that is less) the database refuses the motion
  (`motions_vote_close_after_create`, `motions_target_after_create`)
  and the phone says "Couldn't create the motion", every time. Phones
  that set their time by themselves agree to the second, so this is
  rare; but a
  modified app can also send any times it likes, for example a
  `target_at` that does not fit `delay_minutes`, or a voting time that
  ends next year, and after B40's file a lobby has one open motion at
  most, so that motion stands in the way until every member has voted.
  Fix in two steps. Step 1, a migration file, `needs-owner` to apply:
  `set_motion_timestamps` always sets the three itself, whatever was
  sent: `created_at := now()`, `target_at := created_at +
  delay_minutes`, `voting_closes_at := least(created_at + 10 minutes,
  target_at)` (the rule of B17, which the trigger does not know today).
  Nothing changes for the current app on a phone with the right time.
  Step 2, app, after the file is applied: `CreateMotionRequest` no
  longer carries the two times and `MotionTally.votingClosesAt` goes;
  the row that comes back already holds the database's times. Not the
  other way round: without step 1 the trigger would give every motion
  ten minutes of voting again (B17). Found 2026-12-21.
- [ ] **B46 `needs-owner` (fix written 2026-12-24 as
  `20261224110000_position_time_by_database_only.sql`, to apply): how
  old a position is, is decided by the clock of the
  phone that sent it.** `LobbyView.handleOwnLocationUpdate` sends
  `Date()` as `updated_at` with every position
  (`upsertMemberLocation`), the database stores what it is given (no
  trigger on `member_state`; the update rules only ask for the user's
  own row), and every other phone hides a pin whose `updated_at` is
  more than five minutes before its own `Date()`
  (`LobbyView.visibleLocationRows`). A member whose clock is six
  minutes slow shares the whole night and is on nobody's map but their
  own, with no word about it; one whose clock is fast stays on the map
  for that much longer after sharing has stopped.
  `clear_stale_member_locations` (S5), which empties positions older
  than an hour, reads the same column: a row dated ahead, by a wrong
  clock or a modified app, is kept for as long as the date says, which
  is what S5 was written to prevent. `MemberMapPins.spokenAge` already
  has a line for "a time that lies ahead". Fix as a migration file,
  `needs-owner` to apply: a trigger on `member_state`, before insert
  and update, that sets `updated_at := now()` when `lat` or `lng` is
  written with a new value (also to empty) and otherwise keeps the old
  one, so that the BAC write still leaves the age of the position
  alone (S14). No app change is needed: the phone may go on sending its
  time, it is no longer used. The viewer's own clock still decides the
  five minutes, but then one clock is wrong and not two, and the owner
  of that clock sees every pin go, not just one. Check against a local
  database built from `supabase/schema.sql`: a position write gets the
  server's time, a BAC write keeps it, clearing the position counts as
  a write. Found 2026-12-21.

## 3. Code health

- [x] **Q1: move the BAC maths out of `LobbyView` into a plain type with unit
  tests.** It is private view code today, and the test target has no real tests.
  Done 2026-11-14: `BACCalculator`.
- [ ] **Q2: split `LobbyView.swift` (1,915 lines, about 60 `@State` properties)**
  into a view model plus one view per section. Several PRs.
  - [x] Part 1, 2026-11-17: the graph's visible time window (timeframe, pinch zoom,
    axis ranges) moved to `BACGraphWindow`, with unit tests.
  - [x] Part 2, 2026-11-18: reading the system-event rows ("made it home", "lobby
    closed", "motion due") moved to `LobbySystemEvent`, with unit tests.
  - [x] Part 3, 2026-11-19: the buddy comparison moved to `BuddyComparison`, with
    unit tests.
  - [x] Part 4, 2026-11-20: choosing the graph point under a long press moved to
    `BACGraphInspection`, with unit tests.
  - [x] Part 5, 2026-11-21: deciding a motion (voting over, passed, time to
    announce it) moved to `MotionTally`, with unit tests.
  - [x] Part 6, 2026-11-22: the text typed into the "Add Drink" form and the
    "Edit Drink" sheet moved to `DrinkDraft`, with unit tests; the sheet is its
    own view, `DrinkEditSheet`.
  - [x] Part 7, 2026-11-23: the "Drink History" section is its own view,
    `DrinkHistorySection`; which drinks it lists and which can still be changed
    moved to `DrinkHistory`, with unit tests.
  - [x] Part 8, 2026-11-24: the "Add Drink" and "Widget" sections are their own
    views, `AddDrinkSection` and `QuickAddWidgetSection`. View code only, so no
    new unit tests.
  - [x] Part 9, 2026-11-25: the "Motions" section (new motion form and past
    motions) is its own view, `MotionsSection`. View code only, so no new unit
    tests.
  - [x] Part 10, 2026-11-26: the "Buddy" section is its own view,
    `BuddySection`; its headline ("You are ahead of ...") moved to
    `BuddyComparisonData.headline`, with unit tests.
  - [x] Part 11, 2026-11-30: the "Lobby Actions" section is its own view,
    `LobbyActionsSection`; which buttons it shows, their words and when they
    are off moved to `LobbyActions`, with unit tests.
  - [x] Part 12, 2026-12-01: the header (name, status, invite code) is its
    own view, `LobbyHeaderSection`. View code only, so no new unit tests.
  - [x] Part 13, 2026-12-02: the "Active Motion" pane is its own view,
    `ActiveMotionSection`. View code only, so no new unit tests.
  - [x] Part 14, 2026-12-05: the "Member Map" section (map, pins, re-centre
    button and the two sharing switches) is its own view,
    `MemberMapSection`. View code only, so no new unit tests. Left: the
    graph, and the state and loading code (a view model).
  - [x] Part 15, 2026-12-08: the two taps that "Closing Time", "Delete
    Lobby" and "Leave Lobby" ask for moved to `TwoTapConfirmation`, with
    unit tests; six `@State` properties became two. Left as before: the
    graph, and the state and loading code.
  - [x] Part 16, 2026-12-10: the "Lobby Intoxication Graph" section is its
    own view, `BACGraphSection`, and keeps the graph's five `@State`
    properties itself; the limits of a pinch moved to
    `BACGraphWindow.pinchedDuration`, with unit tests. `LobbyView.swift` is
    about 1,430 lines. Left: the state and loading code (a view model).
  - [x] Part 17, 2026-12-11: the four quick-add buttons at the top of the
    lobby are their own view, `QuickAddBar`; three wrappers around
    `LobbySystemEvent` that nothing called are gone. View code only, so no
    new unit tests. Left as before: the state and loading code. A first
    cut for it is in `docs/agent/log/2026-12-11-lobby-view-part-17.md`.
  - [x] Part 18, 2026-12-12: the invite code of the header (being
    fetched, shown for ten seconds, kept for sharing) moved to
    `InviteCodeReveal`, with unit tests; three `@State` properties became
    one. Left: the rest of the state and loading code, in the groups
    listed in the log of part 17.
  - [x] Part 19, 2026-12-13: the form for a new motion moved to
    `MotionProposal`, with unit tests; three `@State` properties became
    one.
  - [x] Part 20, 2026-12-14: the "Edit Drink" sheet's state and the drink
    being deleted moved to `DrinkCorrection`, with unit tests; four
    `@State` properties became one.
  - [x] Part 21, 2026-12-16: the list of motions, "is being read again"
    and the vote on its way moved to `LobbyMotionList`, with unit tests;
    three `@State` properties became one. Left: location, quick add,
    lifecycle, then drinks and the load itself (log of part 17).
  - [x] Part 22, 2026-12-17: this member's location sharing (the two
    switches, ended, paused after "Made it home", leaving, the last
    upload) moved to `LobbyLocationSharing`, with unit tests; eight
    `@State` properties became one. Left: quick add, lifecycle, then
    drinks and the load itself.
  - [x] Part 23, 2026-12-19: closing, leaving or deleting on its way and
    "the lobby is gone" moved to `LobbyLifecycle`, with unit tests; three
    `@State` properties became one. Quick add was not taken: it would
    rename a property the Q19 pull request of the same day reads. Left:
    quick add, then drinks and the load itself.
  - [x] Part 24, 2026-12-20: what was last written as this member's BAC
    moved to `BACUpload`, with unit tests.
  - [x] Part 25, 2026-12-21: "Made it home" said already or on its way
    moved to `MadeItHomeSend`, with unit tests.
  - [x] Part 26, 2026-12-22: what the map draws, and whether it has been
    moved to the members yet, moved to `MemberMapRows`, with unit tests.
  - [x] Part 27, 2026-12-23: the banner's sentences for "lobby closed",
    "motion due" and "made it home" moved to `LobbyAnnouncement.message`,
    with unit tests.
  - [x] Part 28, 2026-12-24: the Lock Screen buttons (the two switches,
    the custom button, the token, why they cannot be shown) moved to
    `LobbyQuickAddState`, with unit tests; four `@State` properties
    became one. `LobbyView.swift` is 1,483 lines with 34 `@State`
    properties. Left: drinks and the load itself.
- [x] **Q3: fetch member avatars in one query.** `fetchLobbyAnalytics` and
  `fetchMemberLocations` run one `profiles` request per member, the second one every
  20 seconds. Done 2026-11-16.
- [x] **Q4: stop re-simulating every member's BAC on each render.** `body` calls
  `buildBacSnapshot`, so it reruns on every keystroke in the drink form. Done
  2026-11-17: `BACSnapshotCache`.
- [x] **Q5: share the quick-add types between app and widget.** `AppIntent.swift`
  redeclares `QuickAddDrinkPreset`, `LobbyQuickAddContext` and the presets.
  Done 2026-11-14.
- [x] **Q6: remove dead code**: `AuthOTP.swift` (magic link, unused), the
  `SwiftData` import, the unused `mapRegion` San Francisco default. Done
  2026-11-15.
- [x] **Q6b (after S1): remove the `bac_etimate` legacy fallback** once S1 confirms
  the column name. Split out of Q6. Done 2026-11-29: the column is
  `bac_estimate`; the second attempt under the misspelt name is gone.
- [x] **Q7: repo hygiene**: untrack `xcuserdata`, fuller `.gitignore`, a README
  with setup steps (`Secrets.xcconfig`, Supabase). Done 2026-11-15.
- [ ] **Q8: replace polling with Supabase Realtime** for drinks, motions and
  locations (after S1).
  - [x] Step 1, 2026-12-08: the database side, as
    `supabase/migrations/20261208110000_realtime_for_drinks_events_motions.sql`
    (section 0); `needs-owner` from here, an owner applies it. It puts
    `drinks`, `lobby_events` and `motions` into the publication that
    Realtime listens to (it was empty). Locations, the member list and the
    votes stay on the timers on purpose: Realtime sends the key of every
    deleted row to every listener, and for those tables the key contains
    the user's id (see the file and
    `docs/agent/log/2026-12-08-realtime-publication.md`).
  - [ ] Step 2 (after an owner has applied that file): while the lobby
    screen is open, the app listens for changes in `drinks`,
    `lobby_events` and `motions` of its lobby and then runs the refresh it
    already has (`reloadAllDrinksIfNeeded`, `refreshNewDrinksIfNeeded`,
    `refreshMotionsIfNeeded`), at most once every few seconds. The change
    is only a signal; the rows are still read the usual way, so nothing
    new has to be decoded. "Which refresh for which table, and not more
    often than" as a small tested function.
  - [ ] Step 3 (after step 2 has shipped and been seen to work on two
    phones): make the 30-second timer slower for what step 2 covers (for
    example two minutes), keeping it as the fallback for a dropped
    connection.
- [x] **Q9: the motions are fetched twice every 30 seconds.**
  `refreshMotionsIfNeeded` loads motions and votes (two requests), then
  `resolveAndNotifyMotionsIfNeeded` always loads both again, also when no
  motion was closed and nothing was announced, which is nearly always. That
  is four requests per phone every 30 seconds just for motions. Fetch again
  only when this phone closed a motion or wrote a "motion due" note; the
  "fetch again?" decision can be a small tested function. Found 2026-11-25.
- [x] **Q13: the database's timestamps are parsed in five places.** The
  same "try with fractions of a second, then without" lines are written out
  in `PreLobbyView.parseLobbyTimestamp`, `LobbyOpenState.parseTimestamp`
  (`LockScreenQuickAdd.swift`), `LobbyEventFeed`, `LobbySystemEvent` and
  `LobbyBackendService.parsePostgresTimestamp`; four of them build new
  `ISO8601DateFormatter`s on every call, and the hub does it for every row
  at every reload. A format the database could also send would have to be
  taught to all five. Move it to one function with unit tests (with and
  without fractions, six digits of fractions, `+00:00` and `Z`, rubbish
  gives nil) in a file that the widget can see too
  (`LockScreenQuickAdd.swift` already is in both targets), and call it from
  the five places. No behaviour changes. Found 2026-12-01. Done
  2026-12-05: `DatabaseTimestamp`.
- [x] **Q10: a lobby that closed days ago is still polled every 30 seconds.**
  Opening last week's lobby from "Your Lobbies" starts the same timers as a
  live one. The drink, member and location refreshes stop by themselves
  (`shouldContinueLiveUpdates`), but `refreshLobbyActivityStatus` (one
  request) and `refreshMotionsIfNeeded` (two requests) have no such check and
  run every 30 seconds for as long as the screen is open, although nothing
  in a lobby that closed more than five hours ago can change except its
  deletion. Skip both once the live updates have ended and no motion is
  still open for voting; pull-to-refresh still reloads everything. The
  "poll or not" decision can be a small tested function. Found 2026-11-26.
  Done 2026-11-29 (`LobbyPolling`).
- [x] **Q11: `supabase_motions.sql` in the repo root is out of date and
  unsafe to run again.** It is the original script for the motions tables
  and still reads "Run this in Supabase SQL editor". It creates
  `motions_update_member` (every member may change every column of a
  motion) and the trigger function without `security definer`. Once the
  migration of S4 step 2 is applied, running this file again would undo it
  without any error. Everything in it is in `supabase/schema.sql` and the
  files under `supabase/migrations/`. Delete the file, change the line
  about it in `README.md` (line 73) to point at `supabase/schema.sql`, and
  leave the mentions in the logs as they are. Found 2026-11-30. Done
  2026-12-05.
- [x] **Q24 (done 2026-12-24): nobody can see at a glance which migration files have been
  run.** The files are run by hand in the SQL editor, so Supabase's own
  list of migrations knows nothing about them; the only record is the
  ticks in section 0, which an owner sets by hand. The agent has twice
  (2026-12-18, 2026-12-23) worked out the state by reading the database's
  catalogue rule by rule, and an owner who wants to know has no way but
  to do the same. Twelve files are waiting, and seven backlog items wait
  for them. Fix: one read-only file, `supabase/checks/which_migrations_are_applied.sql`,
  that an owner pastes into the SQL editor and that answers with one line
  per file in `supabase/migrations/`: the file's name and "applied" or
  "not applied". Each answer comes from the catalogue alone (no rows of
  any table are read): for example `drinks.created_at` exists
  (`20261216110000`), the rule `drinks_delete_own_recent` exists
  (`20261129110000`), `join_lobby(text, text)` exists (`20261127120000`),
  `lobbies_invite_code_key` is gone (`20261215110000`), `drinks` is in the
  publication `supabase_realtime` (`20261208110000`), `anon` holds no
  right on `drinks` (`20261204110000`). For a file whose later version
  differs from an earlier one (`20261127120000`, changed 2026-12-15) the
  check asks for what only the later version has. The file changes
  nothing and can be run as often as wanted; say so in its first lines.
  Add one line about it to the README's "Migrations" paragraph and to
  the head of section 0, and from then on every pull request that adds a
  migration file adds its line to the check. Verify by building a local
  database from `supabase/schema.sql`, running the check (the four files
  applied on 2026-11-26 say "applied", the rest "not applied"), then
  applying the files one by one and running it again after each. Found
  2026-12-23.
- [ ] **Q12 (after S11 step 2): the database has several rules that say
  the same thing twice.** Rules on a table are joined with "or", so a
  second, looser rule next to a strict one quietly wins; that is how
  `lm_insert_self` (S11) went unnoticed. The live list (read 2026-11-30)
  still has pairs and triples: on `lobbies` three SELECT rules
  (`lobbies_select_active`, `lobbies_select_creator_or_member`,
  `lobbies_select_member_or_creator`); on `lobby_members` two INSERT and
  three SELECT rules; on `member_state` three INSERT and three UPDATE
  rules (one of the INSERT rules is named "user updates own
  member_state"); on `lobby_member_bac_params` two each for INSERT, SELECT
  and UPDATE; on `drinks` two SELECT rules; on `profiles` the owner's
  SELECT rule in two spellings. One migration file that keeps one rule per
  table and command (the strictest one that the app still works with) and
  drops the rest, each drop with a line saying which rule covers it; run
  against a local database built from `supabase/schema.sql` with the app's
  queries as checks. Also drop the unused `posts` table's rules, or the
  table, if an owner agrees (say so in the pull request). Found 2026-11-30.
- [x] **Q14 (done 2026-12-11; after the slideshow pull request #130 is merged): two
  leftovers in `LoginView`.** (1) `readableAuthError` still holds the
  developer's note about the callback URL. Since U17 a cancelled Google
  sign-in never reaches it, so the `if` and its three lines can go, and
  with them the function: the caller can use
  `UserFacingError.message(couldNot:error:)` itself. (2) The mug orb at
  the top still draws a thin white rim (`strokeBorder`, one line); every
  other outline in the app went with issue #128. Both were left out on
  2026-12-10 because #130 deletes the lines right above the first and
  reworks the screen around the second. No behaviour changes. Found
  2026-12-10.
- [x] **Q23 (done 2026-12-24): eleven checks for iOS 16.2 and iOS 17 that can never
  fail.** The app, the widget and both test targets are built for iOS
  26.2 and later (`IPHONEOS_DEPLOYMENT_TARGET`, four times in the
  project file). The code still asks: `if #available(iOS 16.2, *)`
  twice and `@available(iOS 16.2, *)` twice in
  `LobbyLiveActivityService`, once more on
  `LobbyQuickAddActivityAttributes` (`LockScreenQuickAdd.swift`),
  `@available(iOS 17.0, *)` on the four intent types in the widget's
  `AppIntent.swift`, and `if #available(iOS 17.0, *)` in
  `motionVoteButton` and `quickButton` of
  `BeerPartyWidgetLiveActivity`. The last two each have an `else`
  that draws the button as plain text nobody can tap; no phone that
  can install the app ever takes it, so it is a dozen lines that
  are never run, never tried, and have to be kept in step by hand
  (the fallback of `quickButton` already has other colours than the
  real button). Fix: remove the checks and the two `else` branches;
  nothing a user sees changes, the build is the check. U6
  (`needs-owner`) asks whether older phones should be let in: if the
  owners choose a version below iOS 17, this item goes; from 17 up it
  stands as written. Found 2026-12-22.
- [x] **Q15 (done 2026-12-16; after the palette pull requests #148 and #150 are merged):
  two colours in the theme that nothing uses.** Issue #147 gave the app
  one palette: aqua as the only accent, coral for words of warning.
  `AeroTheme.amber` and `AeroTheme.dusk` (`AppVisualTheme.swift`) were
  the colours of "Leave Lobby", "Closing Time" and two slides; after
  #148 and #150 nothing reads them. They could not be deleted in those
  pull requests, because each had to build without the other. Delete
  the two constants (search for `.amber` and `.dusk` first), and check
  that `AeroTheme.leaf` is read only by `chartPalette`; if so, move the
  value into the palette's list and delete the constant too, so that a
  later screen cannot pick up a colour outside the palette by its
  name. No behaviour changes. Found 2026-12-12.
- [x] **Q16 (done 2026-12-17): the hub asks for every member row of every lobby the
  user was ever in.** `PreLobbyView.loadMemberLobbies` reads the user's
  memberships, then all those lobbies with `.in("id", values:
  lobbyIDs)`, then one row per member of all of them with
  `.in("lobby_id", values: lobbyIDs)`, and counts the rows on the
  phone. The count is shown for open lobbies only (`lobbyRow`), and a
  past lobby stays in the list until its host deletes it or the member
  opens it and leaves, so the list mostly grows: after a year of
  weekends the two requests carry a hundred ids in their address
  and bring back several hundred rows to count, at every appearance of
  the hub and every pull-to-refresh. Supabase answers with at most
  1,000 rows by default; beyond that the counts of open lobbies come
  out too low without any error, and the address itself has a limit
  too. Fix: ask for the member rows of open lobbies only (filter the
  ids by `LobbyListItem.isActive` after the second request; usually
  one lobby), and let "which lobbies need a count" be a small tested
  function. Reading the lobbies through the membership in one request
  (`lobby_members` with `lobbies(id,name,is_active,created_at)`
  embedded) would save the id list as well; check with
  `supabase/schema.sql` that the rules allow it before doing so.
  Found 2026-12-16.
- [x] **Q21 (done 2026-12-25): every 20 seconds the map asks for the members' names and
  photos again.** `LobbyBackendService.fetchMemberLocations` sends
  three requests: `lobby_members` (ids and nicknames), `member_state`
  (the positions) and `profiles` (photo paths). The lobby screen runs
  it every 20 seconds (`locationRefreshTimer`) and once more after
  each of its own uploads, for as long as live updates last. The
  first and the third answer what the screen already holds: `members`
  has every member's nickname and photo path, and is kept fresh by
  `refreshMembersIfNeeded` (30 seconds) and `reloadRosterIfChanged`
  (two minutes). Over a night of five hours that is about 1,800
  requests per phone that bring nothing new, on mobile data and on
  the battery, and when the first of them fails the map is not
  refreshed at all. Fix: read only `member_state` (`user_id,lat,lng,updated_at`)
  and join the rows with `members` in a small tested function: the
  name and photo of the member with that id; a position whose user is
  not in the roster is left out (today it is drawn as "Member", which
  S16 names as a way for someone who has left to stay on the map). A
  member who joined within the last 30 seconds then gets their pin at
  the next roster refresh. `MemberLocationData` stays as it is, so
  `MemberMapSection` and `MemberMapPins` do not change. Found
  2026-12-21.
- [x] **Q22 (done 2026-12-25): two reads of the lobby screen ask for more than they
  use.** (1) `LobbyBackendService.fetchLocationSharingSettings` needs
  the two sharing switches and asks for
  `id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background`,
  decoded as a whole `UserProfile`, at every load and every
  pull-to-refresh of a lobby. It is the user's own row, so nobody
  learns anything, but weight, age and gender travel each time for
  nothing, as they did on the hub (Q17). It also uses `.single()`,
  which fails in the same way for "no row" and for "no connection".
  (2) `fetchLobbyMemberIDs`, sent every 30 seconds, asks for
  `user_id,nickname` and uses the ids. Fix: for (1) ask for the two
  columns as a plain list with `limit(1)` and a small row type (as
  `HubProfilePhoto` does for the hub), with "no row" answered as both
  switches off and tested; for (2) ask for `user_id` alone. No
  behaviour changes. Found 2026-12-21.
- [x] **Q17 (done 2026-12-17): the hub reads weight, age and gender to show a photo.**
  `PreLobbyView.loadProfileSummary` asks for
  `id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background`
  with `.single()` and decodes a whole `UserProfile`, and then uses
  `profilePicPath` alone. The body values travel to the phone at every
  appearance of the hub for nothing, and a profile row with one of
  those columns empty (older rows, or a later change to the table)
  fails to decode and takes the photo away, although the photo's path
  was there. Ask for `profile_pic_path` only, as a list with `limit(1)`
  (as `AuthViewModel.refreshProfileState` does, so that "no row" and
  "request failed" can be told apart), decoded into a small type of
  its own with a test for a row that has only that column. No
  behaviour changes when the row is complete. Found 2026-12-16.
- [x] **Q18 (done 2026-12-19): the Lock Screen buttons are written again every 30
  seconds with nothing changed.** `refreshMotionsIfNeeded` ends with
  `syncLiveActivityContext()`, and the timer calls it every 30 seconds
  while quick add is on. Each call encodes the context into the shared
  `UserDefaults` and sends `Activity.update` with a new `updatedAt`
  and a new stale date, also when the token, the custom button and the
  motion are the ones already saved. iOS counts the updates of a Live
  Activity and may slow them down for an app that sends many, and the
  one update that matters (a new motion's "Aye" and "Neigh") is then
  the one that waits. Fix: let `LobbyLiveActivityService.updateContext`
  compare what it is asked to save with `activeContext()` (lobby,
  user, token, custom button, motion id, motion text, "show the vote")
  and do nothing when all are equal and the last write is less than an
  hour old (the stale date is two hours ahead, so an hourly write
  keeps it from passing); "write or not" as a small tested function.
  `hidingMotionVote`, written by the Lock Screen after a vote, must
  stay hidden: the comparison is with the saved context, which then
  says "do not show", so the app's next write (which says the same,
  because the vote is in the list by then) is skipped as intended;
  cover that case in the tests. Do this after B43, which changes the
  same function. Found 2026-12-16.
- [x] **Q19 (done 2026-12-19): with background sharing on, a phone in the pocket most
  likely goes on asking for the whole lobby all night.** The four
  timers of `LobbyView` never look at `scenePhase`; it is read in one
  place, to stop drawing the map. Usually that does not matter: iOS
  suspends an app in the background and its timers with it. With
  "Share my location in background" on, the location updates keep the
  app running, and then every timer goes on firing behind the lock
  screen:
  every 30 seconds the lobby's status, the member ids, the motions
  with their votes, the new drinks and the lobby events (six
  requests); every 20 seconds the other members' positions (three
  requests, for a map that says "Map pauses while app is in
  background"); every two minutes all drinks and the roster; every
  five minutes the BAC write. That is about twenty requests a minute
  for as long as the lobby screen is the open one, on mobile data and
  battery, for things nobody is looking at. What the background does
  need: the phone's own position and its re-send (`LocationResend`),
  whether the lobby has closed (so that sharing ends), and the motions
  while the Lock Screen buttons are on (they show the vote). Fix: a
  small tested function in `LobbyPolling` that says, for "app active
  or not" and "quick add on or not", which of the refreshes a tick may
  run (in the background: status and own position always, motions
  only with quick add on, the rest not), used by the four `onReceive`
  blocks; and one full round of the skipped refreshes when
  `scenePhase` becomes `.active` again, so the screen is not stale for
  up to two minutes after unlocking. Not measured on a phone; an owner
  can see it in Supabase's API request count with one phone locked in
  an open lobby, background sharing on. Found 2026-12-18.
- [ ] **Q20: `LobbyBackendService.swift` is 1,450 lines.** After Q2 it
  is the largest file of the app: fourteen public types at the top
  (errors, `LobbyDrink`, `LobbyMotion`, `LobbyMemberData` and others,
  lines 10 to 201), one struct with every request the lobby makes
  (lines 203 to 1271: joining and making, closing, leaving, deleting,
  drinks, "Made it home", motions, the roster, positions, the BAC
  write), and thirteen row and request types at the end. A change to
  one request means finding it among the others, and two pull requests
  on unrelated requests meet in one file. The way out has been begun:
  `LobbyBackendService+Events.swift` holds the event requests as an
  extension. Fix, one part per run as for Q2, moving code only and
  changing no request: (1) the public types into
  `Core/Models/LobbyData.swift` (or next to `Lobby.swift`); (2)
  motions (`createMotion` to `notifyMotionArrivalIfNeeded`, with
  `LobbyMotionRow`, `LobbyMotionVoteRow`, `MotionNotificationRow`)
  into `LobbyBackendService+Motions.swift`; (3) positions and the BAC
  write into `+Location.swift`; (4) drinks into `+Drinks.swift`; (5)
  joining, making, closing, leaving and deleting into
  `+Lifecycle.swift`. The row types are `private` to the file today;
  each moves with the requests that use it, and one that two parts use
  (`DrinkRow` is read by the load and by the drink requests) loses
  `private` and stays in the main file. Skip a part while an open pull
  request changes the functions it would move. No new unit tests are
  needed for a move; the build and the existing tests are the
  check. Found 2026-12-20.
  - [x] Part 1, 2026-12-25: the three error types and the ten plain
    values (`LobbyRoster`, `LobbyMemberData`, `LobbyDrink`, `LobbyMotion`
    and the others) moved to `Core/Models/LobbyData.swift`, unchanged.
    `LobbyBackendService.swift` is about 1,260 lines. Left: parts 2 to 5.

## 4. UX

- [x] **U1: lobby header**: drop the raw lobby UUID, add a share button for the
  invite code.
- [x] **U2: friendlier errors.** Status lines show raw `localizedDescription` from
  the network layer.
- [x] **U3: map**: frame all visible members, add a re-centre button; today it
  centres once on the first row returned.
- [x] **U4: fix login copy** ("individuals inebreation"). Done 2026-11-16.
- [x] **U5 `needs-owner`: Sign in with Apple.** Google is the only sign-in; App
  Store review generally expects an equivalent option alongside third-party login.
- [ ] **U6 `needs-owner`: deployment target is iOS 26.2**, so only phones on the
  newest iOS can install. Lower it?
- [x] **U7: "Leave Lobby" deletes your drinks on a single tap.** "Closing Time"
  and "Delete Lobby" both need a second confirming tap; "Leave Lobby" calls
  `leaveLobby` at once, which deletes the user's drinks, BAC parameters and
  membership for that lobby with no way back. Ask for confirmation in the same
  two-tap style, with a line saying that the drinks logged in this lobby are
  removed. Found 2026-11-18. Done 2026-11-19; device check still open.
- [x] **U8: Lock Screen quick-add shows developer and raw server text.** The
  dialogs in `BeerPartyWidget/AppIntent.swift` read "No active lobby found. Verify
  App Group is enabled on app and widget." and "Could not add drink. Supabase 401:
  {...}" (the raw response body). After the token expires on a locked phone (B4)
  that 401 text is what the user sees. Map the cases to short sentences: no lobby
  context, expired sign-in ("Open BeerParty to keep adding drinks."), offline,
  anything else. The mapping should be a small function shared with the tests
  (the widget cannot see `UserFacingError` today; U2 left this open). Found
  2026-11-18. Done 2026-11-19.
- [x] **U9: the invite code is hidden while typing and has two names.** "Join
  Lobby" asks for the "Invite code" in a `SecureField`, and "Make Lobby" calls
  the same thing "Lobby password", also hidden. The code is then shown in plain
  text in the lobby header and sent to friends with the share button (U1), so
  hiding it protects nothing, and a typo while joining only shows up as "no
  lobby found". Use a normal text field (no autocorrection, no capitalisation)
  on both screens and call it "Invite code" everywhere. Found 2026-11-20. Done
  2026-11-21.
- [x] **U10: invite codes only work in exactly the same capital and small
  letters.** `joinLobby` looks the code up with an exact match, so a friend who
  is told "beer" and types "Beer" (or the other way round) only sees "No active
  lobby found for that invite code". Compare without regard to case when
  joining and when "Make Lobby" checks that a code is free (`ilike`, with `%`,
  `_` and `\` in the typed code escaped; the escaping is a small tested
  function). Two existing lobbies whose codes differ only in case then both
  match: keep the present "multiple lobbies share that invite code" message for
  that. The lasting fix, generated codes, is part of S2. Found 2026-11-22.
- [x] **U11: the weight field always starts in pounds.** `ProfileSetupView`
  sets `selectedWeightUnit = .pounds` for everyone and shows "Weight (lbs)". A
  new user in Europe who types 75 without noticing the unit is saved as 75 lbs
  (34 kg). Since B15 the weight really is used, so that user's BAC comes out
  too high (the maths has a floor of 40 kg; for a 75 kg person that is about
  40 % above the right value).
  "Edit Profile" also shows a weight entered in kilograms converted to pounds
  each time. Start with the unit of the phone's region (`Locale.current
  .measurementSystem`: kilograms unless it is US or UK), as a small tested
  function, and show the saved weight in that unit. Nothing changes in the
  database: the weight is still stored in pounds. Found 2026-11-24. Done
  2026-11-25; device check still open.
- [x] **U12: "Made it home" stops working at closing time.** The button is
  disabled when the lobby is closed, and `sendMadeItHome` refuses as well. But
  the host normally taps "Closing Time" when the group leaves the bar, which is
  just before people walk home and want to say they arrived. The other phones
  would still show the message: they keep reading new rows for five hours
  after closing (`shouldContinueLiveUpdates`). Allow "Made it home" during
  those five hours (the rule for "can still be sent" as a small tested
  function, shared by the button and the service). The `lobby_events`
  migration (B5 step 1, not applied yet) only allows `made_it_home` rows in an
  open lobby; ship a new migration file that relaxes that rule to the same
  five hours, for an owner to apply together with step 2. Found 2026-11-24.
  Done 2026-11-25 (#59, merged), with
  `20261125110000_allow_made_it_home_after_closing.sql` for an owner to
  apply (B5 step 2).
- [x] **U15: the phone can be turned sideways, and the lobby screen is not
  made for it.** The project allows landscape on iPhone
  (`INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone` lists both
  landscape directions). The lobby screen pins its four emoji buttons to
  the top (two rows, about 135 points) over the form; sideways a phone
  screen is about 390 to 440 points high, so with the title bar roughly a
  third of what is left is covered, and with the keyboard open nothing of
  the form can be seen. The login screen (until #91 is merged) and the
  Lock Screen activity were never laid out for it either. Nobody uses a
  drinks counter sideways: allow portrait only on iPhone (change that one
  build setting, in both configurations of the app target in
  `project.pbxproj`; the iPad line can stay). This is not one of the
  project settings the agent may not touch (signing, team, bundle id,
  entitlements, deployment target). Human check: turn the phone, nothing
  rotates. Found 2026-12-01.
- [x] **U16: VoiceOver cannot tell what the quick-add buttons do.** The
  four buttons at the top of the lobby screen and on the Lock Screen are
  only an emoji (`quickAddEmojiButton` in `LobbyView`, `quickButton` in
  `BeerPartyWidgetLiveActivity`). VoiceOver reads the emoji's own name:
  "beer mug", "wine glass", "tumbler glass" (the shot) and "droplet" (the
  water), with no word that a tap adds a drink at once, or how much. Give
  each an accessibility label from its preset, for example "Add beer, 330
  millilitres, 5 percent" (and "Add water, 250 millilitres" without the
  percent), as one small tested function on `QuickAddDrinkPreset`, which
  app and widget share; the widget's "Custom" button gets the custom
  drink's name the same way. `LobbyView` should then take its four buttons
  from `QuickAddDrinkPreset.defaults` instead of repeating the numbers.
  Found 2026-12-01. Done 2026-12-05; a check with VoiceOver on a phone is
  still open.
- [x] **U13: a forgotten drink can only be added as "just now".**
  `insertDrink` always saves `consumed_at` as the moment of the tap, and the
  edit sheet changes name, volume and ABV but not the time. Someone who logs
  the two beers from the last hour when they remember to gets both at the
  same minute: the BAC shown is too high at first and stays too high for
  longer than it should, and the graph shows a jump that did not happen. Add a
  "When" choice to the "Add Drink" form (now, 15, 30, 45, 60 minutes ago;
  "now" by default, the quick-add buttons stay "now") and pass the time to
  `insertDrink`. The 15-minute window for editing and deleting counts from
  `consumed_at`, so a drink added as "30 minutes ago" could not be corrected
  at all: note that in the form, or count the window from when it was added
  (needs a column, so after S1). The time from the choice (never in the
  future, never before the lobby was made) can be a small tested function.
  Found 2026-11-26. Done 2026-11-29 (`DrinkTime`); the form says that a
  drink placed 15 minutes back or more cannot be corrected afterwards.
- [x] **U24 (done 2026-12-25): from the ninth member on, two lines of the graph have
  the same colour.** `BACGraphSection` colours the lines with
  `chartForegroundStyleScale(range: AeroTheme.chartPalette)`, and the
  palette has eight colours. Swift Charts starts again at the first
  colour when there are more lines than colours, so in a lobby of
  nine the ninth member's line is aqua like the first one's, in a
  lobby of twelve four pairs look alike. Nothing limits the size of a
  lobby. The name at the end of each line still tells them apart, but
  where two lines of one colour cross, which goes on as which cannot
  be seen, and the names sit on top of each other when the values are
  close. B8 made sure that two members never share a line; this is
  the same confusion by colour. Fix: keep the eight colours and give
  the second round another stroke (dashed), the third a dotted one:
  a small tested function "colour and dash for the nth line", with
  the lines ordered by user id so that every phone draws the same
  member in the same way, and `lineStyle` set from it in the
  `LineMark`. The point and the name at the end of the line keep the
  colour. Not seen on a phone (it needs nine accounts); it follows
  from how Swift Charts documents a scale whose range is shorter than
  its domain. Found 2026-12-22.
- [x] **U25 (done 2026-12-26, as the fix describes; the check on a phone with a Dynamic Island is still open): the two small buttons in the Dynamic Island most likely
  do nothing but open the app.** On phones with a Dynamic Island the
  Live Activity shows, while the phone is in use, a beer on the left
  and a drop of water on the right (`compactLeading` and
  `compactTrailing` in `BeerPartyWidgetLiveActivity`), each written
  as a `Button(intent: QuickAddDrinkIntent(...))` like the buttons on
  the Lock Screen. As far as Apple's documentation says, iOS runs
  such buttons on the Lock Screen and in the expanded island only: a
  tap on the compact island opens the app, whatever was tapped, and
  a long press expands it. So a user who taps the beer expects a beer
  to be added, lands in the app instead, and no drink is logged; or,
  if iOS does run them there, a touch as small as a fingertip on the
  status bar adds a drink with no word that it did. Either way an
  owner should try it once on such a phone. Fix, if the tap opens
  the app: draw the two sides as plain pictures and not as buttons
  (the mug on the left as in `minimal`; on the right a sign that a
  motion is open for voting when `shouldShowMotionVote` is true, and
  nothing otherwise), so that nothing looks like a button that is
  not one. The expanded island keeps its buttons. View code only; the
  check is a phone with a Dynamic Island. Found 2026-12-22.
- [ ] **U14 `needs-owner`: the four confirmations are asked again at every
  sign-in.** `LoginView` keeps "I am at least 18" and the three promises
  only in memory (`@State`). After "Sign Out", after the session has ended
  by itself, and after reinstalling, a user who has an account must switch
  all four on again before any sign-in button works. It also means there
  is no record of when a user agreed. Owner decides between: leave it (the
  reminder is wanted each time); remember on the phone that they were
  accepted and show them only once per installation; or save an
  "accepted at" time in `profiles` (needs a column, so a migration) and ask
  again only when the text changes. The second is a small change with a
  tested "must ask" function; the third is the one to pick if the
  confirmations are meant to count for anything later. Found 2026-11-30.
- [x] **U17: closing the Google sign-in sheet shows a developer's note.**
  `LoginView.readableAuthError` answers a cancelled web sign-in with
  "Authentication was canceled. If this happened automatically, check
  callback URL config in Supabase and Google.", shown as "Google sign-in
  failed: ...". A user who taps "Continue with Google" and then closes
  the sheet has not failed at anything and can do nothing about a
  callback URL. Apple's button next to it already treats closing the
  sheet as no error (`AppleSignIn.isCancellation`). Do the same for
  Google: no message after a cancel, with the "was this a cancel" check
  as a small tested function. Found 2026-12-08.
- [x] **U18 (done 2026-12-11): opening a lobby most likely announces "Widget quick add
  activated." every time.** The "Lock Screen Quick Add" switch reports
  every change of its value (`QuickAddWidgetSection`, `onChange`), also
  when the lobby screen sets it itself. When a lobby with quick add on is
  opened, `loadQuickAddWidgetState` puts the switch on, the switch
  reports "on", and `setQuickAddWidgetEnabled(true)` runs as if the user
  had tapped: the banner at the bottom says "Widget quick add activated."
  on every visit, and the sign-in is fetched once more. Fix: tell a tap
  from the screen's own setting. The simplest way is a binding in
  `QuickAddWidgetSection` whose setter calls `onEnabledChange` (a setter
  only runs for the user's tap) instead of `onChange`; the lobby screen
  then sets its own state without a report. Check on a device that the
  banner still appears after a real tap, and that the refusals of B34
  (Live Activities off, lobby closed) still put the switch back. Found
  2026-12-10.
- [x] **U23 (first step done 2026-12-25: a notification planned on the
  phone; a push from the server for phones that never saw the result
  stays open and is `needs-owner`): "Motion time" only reaches phones
  that have the lobby open.** When a motion has passed and its time has come, the lobby
  screen puts "Motion time: Head towards ..." into its banner
  (`resolveAndNotifyMotionsIfNeeded`, `announceNewSystemNotices`). The
  app sends no notification of any kind (`UNUserNotificationCenter` is
  used nowhere), so a phone in a pocket, which is where phones are in
  a bar, says nothing; its owner hears from a friend that the group is
  leaving, or does not. If no phone has the lobby open at that
  moment, nobody is told until someone opens it. The vote buttons on
  the Lock Screen show that a motion exists, not that it passed or
  that it is time. Fix without a server, as a first step: when the
  lobby screen learns that a motion has passed and its `target_at` is
  still ahead, it plans a local notification for that time ("Motion
  time: Head towards ...", with the lobby's name), under the motion's
  id so that it is planned once, and takes it back when the lobby
  closes, is left or deleted, or the user signs out. "What to plan
  and what to take back", from the motions as read and the ones
  already planned, as a small tested function. Permission is asked
  the first time the user proposes a motion or votes, not at launch,
  and a refusal changes nothing else. This reaches every phone that
  had the lobby open between the result and the time, which with a
  vote of a few minutes is most of them. A phone that never saw the
  result needs a push from the server (`needs-owner`: an APNs key and
  an edge function; the agent may not deploy either). Owners: this
  adds a permission prompt; if you do not want one, say so in an
  `agent-queue` issue or tag this item `needs-owner`. Found
  2026-12-21.
- [ ] **U19 (step 1, the migration file, written 2026-12-16 as
  `20261216110000_drinks_created_at_for_edit_window.sql`, section 0; the
  app step waits until an owner has applied it): a drink logged for earlier in the evening cannot be
  corrected, not even a second after adding it.** Follow-up of U13.
  The 15 minutes for "Edit" and "Delete" count from `consumed_at`, the
  time the drink was drunk (`DrinkHistory.canModify`, `updateDrink`,
  `deleteDrink`, and the rules in
  `20261129110000_leave_lobby_and_own_drink_rules.sql`), because
  `drinks` has no column for when the row was added. A drink added with
  "When: 15 minutes ago" or earlier therefore has no "Edit" or "Delete"
  from the start: a slip (0.5 l typed as 5, wine instead of beer, the
  same drink added twice) stays in the user's BAC and on everybody's
  graph for the night. U13 could only warn about it in the form
  ("Check it before adding"); the column it named as the real fix
  waited for S1, which is done. Fix in two steps. Migration file: add
  `created_at timestamptz not null default now()` to `drinks` (existing
  rows get the time of the migration, which only matters for fifteen
  minutes) and let the update and delete rules ask for `created_at >=
  now() - interval '15 minutes'`; write it so that it also works when
  the file of B27 has not been applied yet (create the two rules if they
  are missing). App, after an owner has applied it: read `created_at`
  with the drinks, let `DrinkHistory.canModify` and the two requests
  use it (falling back to `consumed_at` when the column is missing in
  the answer), and drop the warning line from `DrinkTime`. The database
  sets the time, so a phone with a wrong clock no longer shortens or
  lengthens its own window. Found 2026-12-13.
- [ ] **U26: the Lock Screen buttons most likely give no sign that
  a drink was added.** `QuickAddDrinkIntent` and `CastMotionVoteIntent`
  answer with a dialog ("Added Beer.", "Couldn't add the drink. You
  seem to be offline.", "Aye vote submitted."), and U8, B11, B20 and
  B32 put a good deal of care into those sentences. As far as Apple's
  documentation says, a dialog is what Siri and the Shortcuts app show;
  for a button on a widget or a Live Activity iOS runs the intent and
  shows nothing but the activity itself, which after an added drink
  looks exactly as before. Nobody has written down having seen one of
  these sentences on a phone (the logs of U8 and B20 say "not tested on
  a device"). If that is so, the user cannot tell an added drink from a
  failed one without unlocking, and an expired sign-in ("Open
  BeerParty, then try again.") is never said at all. Fix: show the
  outcome in the activity. Add an optional `lastResult` to
  `LobbyQuickAddActivityAttributes.ContentState` (optional, so that a
  running activity of the old shape still decodes): the sentence and
  when it was written. The intents set it with `activity.update`, as
  `hideVoteButtons` already does for the vote, and the Lock Screen and
  the expanded island show it as one small line under the buttons for
  as long as it is fresh ("Added Beer · 23:41"). "Which line, and for
  how long" as a small tested function next to `QuickAddFailure`. The
  dialogs stay for Shortcuts. An owner should first tap a button on a
  locked phone once and say whether a sentence appears; if it does,
  delete this item. Found 2026-12-26.
- [ ] **U27: the hub is not read again when the app comes back.**
  `PreLobbyView` loads "Your Lobbies" in `onAppear` and on
  pull-to-refresh only; unlike `LobbyView` it does not look at
  `scenePhase`. Whether a lobby is open is worked out once, at that
  load (`LobbyExpiry.isOpen(..., now:)`), and kept. Someone who leaves
  the app on the hub in the evening and opens it the next day sees
  yesterday's lobby as "ACTIVE" with yesterday's member count, taps
  it, and is told inside that it is closed; a lobby the host closed or
  deleted in the meantime is shown as open in the same way, and a
  profile photo changed on another phone stays the old one. Nothing
  says "pull down to refresh". Fix: when `scenePhase` becomes
  `.active` and the last load is more than a minute old, run
  `loadInitialData()` again (it already keeps what is shown when the
  request fails, B13 and B39). "Is a reload due" as a small tested
  function, `HubReload.isDue(lastLoadedAt:now:)`. No new request and
  no database change. Found 2026-12-26.
- [x] **U20 (done 2026-12-19): who has made it home is said once and shown nowhere.**
  A "Made it home" reaches the other phones as one line in the status
  banner ("... is safely at the fortress of dreams."), on phones that
  have the lobby screen open at that moment. The banner holds one
  message: the next "Added Beer." or failed request replaces it, and
  of two members who arrive within the same 30 seconds only the later
  one is named (`LobbyEventFeed.announcement` takes the latest).
  Someone who opens the lobby afterwards is told nothing at all:
  `loadLobbyAnalytics` puts everything that has happened so far into
  `systemNotices` as "known" on purpose, and nothing on the screen
  reads that list for display. So the question the button exists for,
  "is everybody home?", cannot be answered by looking at the lobby;
  the sender alone has a line ("You made it home"). Fix: a tested
  function `LobbyEventFeed.homeUserIDs(in:)` over the notices that are
  already loaded, handed to `LiveBACRows.rows`, and in
  `LiveBACSection` a small house symbol with "Home" next to the name
  of each such member (in the VoiceOver label too). No new request and
  no database change; it works with the prefixed rows and with
  `lobby_events`. Found 2026-12-18.
- [x] **U21 (done 2026-12-19; B44's pull request #171 is merged): with "Precise
  Location" off, sharing shows no pin and no reason.** Since B44 a
  position is shared only when its circle of uncertainty is at most
  150 metres (`PositionQuality`). A phone on which the user has
  switched "Precise Location" off for the app only gets positions
  that are kilometres wide, so none passes: the switch says "on",
  no pin appears on any phone, and the line under the switch stays
  silent, because `LocationTrackingPlan.needsSettingsHint` only knows
  "no permission at all". (Before B44 such a phone put a pin
  kilometres off on everybody's map, which was worse.) Fix: let
  `LocationTrackingService` publish `accuracyAuthorization` next to
  `authorizationStatus` (the same delegate call reports both), add
  `LocationTrackingPlan.needsPreciseHint(wantsTracking:status:accuracy:)`
  with tests, and show under the switch: "Precise Location is off for
  BeerParty, so your position is not shown. Switch it on in the
  Settings app (BeerParty > Location)." Noted in the log of B44,
  2026-12-17. Found 2026-12-18.
- [x] **U22 (done 2026-12-25): the BAC is shown in per mille only.** The lobby writes
  "0.80‰" in the Live BAC list (`LiveBACSection`), in the buddy
  comparison (`BuddySection`, `BuddyComparison.headline`), under the
  finger on the graph (`BACGraphSection`) and says "per mille" to
  VoiceOver. That is the unit of most of continental Europe. In the
  United States, Canada, the United Kingdom, Australia and New Zealand
  the same value is written as a percentage, "0.080%", and the limit
  people know is "0.08". A user there reads "0.80" as ten times what
  it is, or cannot place the sign at all. The app already follows the
  phone's region for the weight (`WeightUnitPreference`, U11). Fix: a
  small tested type `BACUnit` (`perMille`, `percent`) chosen from
  `Locale.current.region` in the same way, with one function that
  writes a value (per mille with two decimals as today, percent as a
  tenth of the value with three decimals) and one for the spoken form
  ("0.08 percent"); the four places above use it, and the numbers on
  the graph's left axis too. The value itself, what is stored and what
  is uploaded stay in per mille. Owners: if you would rather have one
  unit for everybody, or a switch in the profile, say so in an
  `agent-queue` issue; otherwise the region decides. Found 2026-12-20.
- [ ] **U29: nobody is told how many ayes a motion needs, and members
  who have gone home count against it.** A motion passes with more
  than two thirds of *all* members of the lobby voting aye
  (`MotionTally.passingShare`, and the same rule in the database's
  `close_expired_motions`); who does not vote counts as a no. The
  "Active Motion" section shows "Aye: 3 • Neigh: 0" and "Voting closes
  ... or when all members vote", and afterwards "Passed" or "Did not
  pass" (`ActiveMotionSection`, `MotionsSection`); the number that
  decides is said nowhere. Exactly two thirds is not enough: in a
  lobby of three all three must say aye, in a lobby of six five. And a
  member stays a member after "Made it home", or with the phone in a
  coat: in a lobby of six of whom two are home, all four who are still
  out vote aye and the motion does not pass (4 of 6), with nothing on
  the screen to say why. Late in the night, when a motion "let's go to
  ..." matters most, it can hardly pass at all. Fix in two steps.
  Step 1, app only: a small tested function
  `MotionTally.ayesNeeded(memberCount:)` (the smallest number above
  two thirds: 1, 2, 3, 3, 4, 5 for one to six members), shown under
  the count as "Passes with 5 of 6 ayes", and next to "Did not pass"
  as "4 of 6 ayes, 5 needed". Step 2, owners decide first: whether
  members who have sent "Made it home" should still count (and
  whether exactly two thirds should pass). If the rule changes it
  changes in the database, as a migration file for
  `close_expired_motions` and the all-voted trigger, with
  `MotionTally` following. Found 2026-12-31.
- [ ] **U30: a drink's volume can only be typed and read in
  millilitres.** The weight starts in the unit of the phone's region
  (U11) and the BAC is written the way the region writes it (U22),
  but the drink form asks for "Volume (ml)" everywhere
  (`AddDrinkSection`, `DrinkEditSheet`), the history and the custom
  button line say "355 ml" (`DrinkHistorySection`,
  `QuickAddWidgetSection`), the limit says "Volume can be at most 2000
  ml." (`DrinkInputLimits`) and VoiceOver reads the quick-add buttons
  as "330 millilitres" (`QuickAddDrinkPreset.accessibilityLabel`). In
  the United States cans, bottles and glasses are marked in fluid
  ounces: a user there has to know that 12 oz is 355 ml, or guess, and
  the BAC is as good as that guess. Fix, app only: a small tested type
  like `BACUnit`, say `DrinkVolumeUnit` (`.millilitres`, `.fluidOunces`;
  US fluid ounce = 29.5735 ml), chosen by
  `Locale.current.measurementSystem == .us`. What is typed is read in
  that unit and turned into millilitres before anything else sees it
  (`DrinkDraft.volumeMl`); what is shown and spoken goes through it
  ("12 fl oz", one decimal when it is not whole); the limit message
  names the limit in the same unit. Stored, uploaded and calculated
  values stay millilitres, and nothing in the database changes. Not
  part of this: the quick-add drinks themselves (a "Beer" is 330 ml
  everywhere, a US can is 355, a British pint 568); owners, say so in
  an `agent-queue` issue if they should follow the region too. Found
  2026-12-31.
- [ ] **U31: the same screen writes numbers with a point and with a
  comma.** On a phone whose region writes a decimal comma (Germany,
  most of Europe) the lobby shows "0.80‰" in "Live BAC", in the buddy
  comparison and under the finger on the graph, because `BACUnit`
  builds its text with `String(format:)`, which always writes a point.
  The graph's left axis right next to it is drawn with `.number`
  (`BACGraphSection`), and the drink history with `Text` and
  `specifier:` (`DrinkHistorySection`, `QuickAddWidgetSection`), which
  both follow the region: "0,8" and "5,0%". The same in the forms:
  "Edit Drink" opens with "5.0" (`DrinkDraft.init(editing:)`), and the
  profile shows the weight as "74.8" (`WeightUnitPreference.displayText`,
  `ProfileSetupView.formattedWeight`), on phones where the keyboard
  only has a comma. Typing works either way since B6
  (`DecimalInput`); this is only about what is shown. That the two
  `Text` lines follow the region was read from Apple's documentation,
  not seen on a phone. Fix, app only: one small tested function, say
  `LocalNumber.text(_:decimals:locale:)` on `NumberFormatter` or
  `FormatStyle` with a fixed number of decimals and no grouping, used
  by `BACUnit` (all three texts and the spoken one), the buddy's
  "standard beers", `DrinkDraft` and the two weight texts; tests with
  `de_DE` and `en_US`. Check that everything it writes is read back by
  `DecimalInput.parse`. Found 2026-12-31.
- [ ] **U32 `needs-owner`: the buddy comparison words drinking as a
  race.** The "Buddy" section says "You are behind Anna." with an
  arrow pointing down, and under it "1.50 standard beers behind"
  (`BuddyComparisonData.headline`, `standardBeerCaption`,
  `BuddySection`): the natural reading is "one and a half beers to
  catch up". The "Live BAC" list is ordered highest first with a bar
  that is full for the highest BAC in the lobby (`LiveBACRows`). The
  code is careful elsewhere (one colour for ahead and behind, the
  three promises before sign-in, the disclaimer), but these words are
  what a user and an App Store reviewer read. Apple's review guideline
  on physical harm does not allow apps that encourage excessive
  amounts of alcohol (1.4.3 at the time of writing; read the current
  text), and S7 and S13 show the app is meant for the store. Owners
  decide: keep the wording; or make it neutral ("Anna's BAC is 0.30‰
  higher than yours", no "ahead", "behind" or beers to go); or turn
  the section into a looking-after-each-other line ("Anna is well
  above you. Check on her."), which fits the third promise. Any of the
  three is a small app-only change the agent can make once it is
  chosen: the words live in `BuddyComparisonData` and are covered by
  `BuddyComparisonTests`. Found 2026-12-31.
- [ ] **U33: a sign-in link that fails says nothing, and any
  `beerparty://` link is handed to sign-in.** `BeerPartyApp` gives
  every link the app is opened with to `supabase.auth.session(from:)`
  and, when that throws, only prints the error. None of the three
  sign-in ways on the login screen needs this: Google's answer comes
  back inside the web sheet (`signInWithOAuth` with `launchFlow`),
  Apple's as a token, and the email way has the user type a code. What
  is left is the link in the sign-in mail, if the project's mail
  template still has one beside the code (not known from the repo).
  If it has: a link that is too old, was already used, or is opened on
  another phone than the one that asked for it, opens the app and
  nothing happens; the user is left on the login screen, or on the
  code sheet, without a word. If it has not: the handler is dead code
  that still takes any `beerparty://...` address from any app or web
  page and tries to sign in with it. Fix, app only: a small tested
  function that says what a link is (the login callback with a code,
  the login callback with an error, or something else); something
  else is ignored; a failed callback puts one line on the login
  screen ("That sign-in link didn't work. It may be too old or
  already used. Ask for a new code."), through `AuthViewModel` so
  that `LoginView` can show it; the `print` goes. Owners: if the mail
  has no link, say so and the agent removes the handler and the URL
  scheme's use for it instead. Found 2026-12-31.
