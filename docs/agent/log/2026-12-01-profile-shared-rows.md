# 2026-12-01: issue #71, the profile and the hub use the theme's shared pieces

- A tidy-up that the log of 2026-11-29 (profile screen, #89) promised:
  that pull request carried its own copy of the glass behind the form's
  rows, because the lobby pull request (#79) was adding the same thing to
  the theme on the same day. Both are merged now.
- `ProfileSetupView.swift`: the three sections use the theme's
  `aeroRows()`; the private copy (`ProfileGlassRowBackground`,
  `profileGlassRows()`) is deleted. The two were the same, value for value.
- `PreLobbyView.swift`: the green "ACTIVE" capsule of a lobby row is the
  theme's `AeroStatusPill`, which #79 made from exactly these lines.
- Nothing should look different. The gain is that a later change to the
  glass or the pill in `AppVisualTheme.swift` reaches every screen.
- No logic changed, so no new unit tests.
- Verified: build and unit tests in CI; the removed lines were compared
  with the theme's by reading (same material, same white 4 % wash, same
  separator tint; same font, padding, colour and capsule for the pill).
- Human check on a device (a glance is enough):
  - "Edit Profile" from the hub: the "Profile" and "Location Sharing"
    panes are glass as before.
  - Hub: an open lobby still has its green "ACTIVE" capsule.
- Backlog: nothing to tick; the work is tracked in issue #71.
