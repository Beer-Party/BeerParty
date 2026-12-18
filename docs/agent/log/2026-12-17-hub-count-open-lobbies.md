# 2026-12-17: Q16, the hub counts the members of open lobbies only

- Before: `PreLobbyView.loadMemberLobbies` read the user's
  memberships, then those lobbies, then one row per member of all of
  them, and counted the rows on the phone. The count is shown for
  open lobbies only, and past lobbies stay in the list, so the third
  request grew with every lobby the user was ever in (and beyond
  1,000 rows the counts would have come out too low without an
  error).
- Now: the lobbies are read as before, each is marked open or past
  (`LobbyExpiry.isOpen`, as before), and the member rows are asked
  for the open ones only: `HubMemberCounts.lobbyIDsToCount`. With no
  open lobby the third request is not sent at all.
  `HubMemberCounts.counts` counts the rows and
  `HubMemberCounts.shownCount` gives a row's number (one at least,
  as before).
- Nothing a user sees changes: an open lobby shows its members, a
  past one its date.
- Not done: reading the lobbies through the membership in one request
  (`lobby_members` with `lobbies(...)` embedded). The item names it
  as a further saving; it changes which rule of the database answers
  the request and should be tried against a database first. The
  second request still carries every lobby id.
- Seven new tests in `HubMemberCountsTests`: only open lobbies are
  asked for, in their order; only past ones or none ask for nothing;
  rows are counted per lobby; a lobby's row shows its count; a lobby
  without a count shows one.
- `PreLobbyView.swift`: only `loadMemberLobbies` changes. Today's Q17
  changes `loadProfileSummary`, the next function; this branch and
  that one were merged together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone; the
  request itself needs the database.
- Human check on a phone:
  - The hub lists an open lobby with "ACTIVE" and the right number of
    members (try one with two phones in it), and past lobbies with
    their date.
  - With no open lobby the list still loads.
- Backlog: Q16 ticked.
