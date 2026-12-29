# 2026-12-25: Q21, the map asks for positions only

- Before: every 20 seconds, and after each of its own uploads, the lobby
  screen sent three requests for the map: `lobby_members` (ids and
  nicknames), `member_state` (the positions) and `profiles` (photo
  paths). The first and the third brought what the screen already
  holds in `members`. When the first one failed, the map was not
  refreshed at all.
- Now: one request, `member_state` with `user_id,lat,lng,updated_at`
  (`LobbyBackendService.fetchMemberPositions`). The name and photo of
  each pin come from `members`, joined in
  `MemberPositions.rows(positions:members:)`.
- A position whose user is not in the roster is left out. Before, it
  was drawn under the name "Member" (S16 names that as a way for
  someone who has left to stay on the map).
- `MemberLocationData`, `MemberMapRows`, `MemberMapSection` and
  `MemberMapPins` are unchanged.
- Gone from `LobbyBackendService`: `fetchMemberLocations` and the
  private row type `MemberStateLocationRow` (now `MemberPositionRow`,
  in `MemberPositions.swift`, so that reading it can be tested).
  `fetchProfilePicPaths` stays; the roster uses it.
- What a user could notice: a member who joined within the last 30
  seconds gets a pin once the roster has been read again (30 seconds
  at most), and then at the map's next refresh (20 seconds). A changed
  nickname or photo reaches the pin with the roster reload (two
  minutes), as it does in the lists.
- Eleven new tests in `MemberPositionsTests`: the columns asked for,
  reading a row, rows without a position or with an unreadable time,
  the join (name, photo, no photo, not a member, no position, order,
  empty roster, a member listed twice).
- `LobbyView.swift`: two lines in `refreshMemberLocations`. The open
  pull request #194 (Q2 part 28) changes other lines of the file, the
  nearest about twenty lines further down; checked against its diff.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on two phones in one lobby, both sharing their location:
  - Both pins appear with the right names and photos, as before.
  - A third account joins and shares: its pin appears within about a
    minute.
  - One phone leaves the lobby: its pin goes from the other's map.
- Backlog: Q21 ticked.
