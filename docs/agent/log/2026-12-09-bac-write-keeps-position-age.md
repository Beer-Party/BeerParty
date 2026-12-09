# 2026-12-09: S14 first step, logging a drink no longer makes an old map position look fresh

- Backlog item S14, first step (the one that needs no decision).
- `member_state.updated_at` is the age of a member's position: the map
  shows a pin while it is under five minutes old, and the database
  clears positions by it. The BAC upload (every five minutes and after
  each drink added, changed or deleted) wrote `updated_at` as well. So
  when a position had been left in the row (location switched off in
  iOS Settings, "Allow Once" run out, or the clearing failed without
  signal), every drink put the member back on everyone's map at the
  old place for five minutes and pushed the server's clearing back.
- Changed: `UpsertMemberBACRequest` has no `updatedAt` any more, so the
  request carries `lobby_id`, `user_id` and `bac_estimate` only. On an
  existing row the database then changes the BAC and nothing else. The
  now unused `timestamp` parameter is gone from
  `LobbyBackendService.upsertMemberBAC` and the coordinator; in
  `LobbyView` one line (the argument) is removed.
- Checked in `supabase/schema.sql`: no trigger touches
  `member_state.updated_at`, and the column has `default now()`, so a
  first row written by a BAC upload is still valid (it has no position,
  so its age shows nothing).
- Nothing in the app reads `updated_at` as "the BAC's age"; the only
  read of `member_state` is for the map.
- Tests (`MemberStateRequestTests`): the BAC request has exactly three
  fields and no `updated_at`; a position write still carries its time.
- Verified: build and unit tests in CI.
- Human check on a device (two phones, one lobby): on phone A share
  the location, then switch location off for the app in iOS Settings.
  Wait until A's pin has gone from B's map (five minutes), then log a
  drink on A. A's pin must not come back on B.
- Backlog: S14's first step is ticked inside the item. The item itself
  stays open and is now tagged `needs-owner`: the second step is the
  owners' decision whether the BAC should be uploaded at all (nothing
  reads it today).
