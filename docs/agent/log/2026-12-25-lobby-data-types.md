# 2026-12-25: Q20 part 1, the lobby's plain types have their own file

- Before: `LobbyBackendService.swift` began with fourteen types that
  send no request: three errors (`LobbyJoinError`, `LobbyLifecycleError`,
  `DrinkMutationError`) and eleven values (`LobbyAnalyticsPayload`,
  `LobbyRoster`, `LobbyMemberData`, `MemberLocationData`,
  `LocationSharingSettings`, `LobbyDrink`, `LobbyBACParamsData`,
  `LobbyMeta`, `LobbyMotionVote`, `LobbyMotion`).
- Now: they are in `BeerParty/Core/Models/LobbyData.swift`, next to
  `Lobby.swift`. Lines 10 to 201 of the old file were moved as they
  were (compared line by line: identical); the new file has a short
  comment at the top and needs `Foundation` only.
- `LobbyBackendService.swift` went from 1,450 to about 1,260 lines and
  now begins with the service itself. No request, no name and no
  access level changed.
- Target membership: the app's folder is read by Xcode as a whole, and
  the widget takes `Core/Models/LockScreenQuickAdd.swift` only, so the
  new file is in the app and not in the widget, as the types were
  before.
- No new unit tests: nothing but the place of the code changed. The
  build and the existing tests (which use most of these types) are
  the check.
- Today's branches for Q21 and Q22 change functions further down in
  `LobbyBackendService.swift`; all three were merged together in a
  scratch copy without conflict. Open pull requests #191 to #196 do
  not touch the file.
- Verified: build and unit tests in CI.
- Human check: none needed beyond the usual look at the lobby after
  merging; nothing a user sees changes.
- Next parts, one per run: (2) motions into
  `LobbyBackendService+Motions.swift`, (3) positions and the BAC write,
  (4) drinks, (5) joining, making, closing, leaving and deleting. Part
  3 should wait until the Q21 and Q22 pull requests are merged, since
  they change functions it would move.
- Backlog: Q20 part 1 ticked; the item stays open.
