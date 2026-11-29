# 2026-11-29: Q6b, the misspelt `bac_etimate` fallback is gone

- Before: when writing a member's BAC to `member_state` failed for any
  reason, `upsertMemberBAC` tried a second time with the column name
  `bac_etimate` (a misspelling from an early version of the table). The
  schema snapshot (S1) shows the column is `bac_estimate` and nothing else,
  so the second attempt could never work. It only cost a second request
  while offline, and its error ("no such column") replaced the real one.
- Now: one request. If it fails, the real error goes to the caller, which
  already decides whether to show it (`LobbyWriteOrigin`).
- Also removed: the `bacEtimate` field of `UpsertMemberStateRequest`, the
  row written when joining or making a lobby. It was always empty and so
  never sent, but it carried the wrong column name and would have made the
  database refuse the request the day someone filled it in.
- `UpsertMemberBACLegacyRequest` is deleted. No "etimate" is left in the
  code.
- Nothing changes for users, and nothing in the database.
- Tests: `MemberStateRequestTests` (the BAC is sent as `bac_estimate`; the
  first row sends only the lobby, the user and the time).
- Verified: build and unit tests in CI. The column name was read from
  `supabase/schema.sql` and again today from the live table's structure
  (read only).
- Human check on a device: add a drink in a lobby with two phones; the other
  phone's "Live BAC" still updates as before.
- Backlog: Q6b ticked.
