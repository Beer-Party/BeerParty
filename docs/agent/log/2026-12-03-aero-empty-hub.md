# 2026-12-03: issue #71, the hub when you are in no lobby

- Asked for in issue #71 by an owner. A new user's first view of the hub is
  "No lobbies yet" under "Your Lobbies". Its symbol was still from the old
  yellow look: a yellow party popper on a pale yellow disc, the last yellow
  thing in the app once the login screen (#91) is merged.
- `LobbyListEmptyState.swift`: the symbol is white in a glossy aqua bubble,
  made the same way as the theme's main button (same two blues, light on
  the upper half, bright edge, aqua glow). The two lines of text use the
  rounded typeface like the rest of the hub. The words are the same.
- Only this one file changed. `PreLobbyView`, which shows it, is edited by
  #98 and #100 and was left alone.
- Why only one pull request today: fourteen `agent` pull requests were open
  at the start of the run and the limit is fifteen. All fourteen have green
  CI and no conflict with `main`; they wait for review.
- Issue #70 is older and would have come first, but nothing is left to do
  there without your word: Apple, Google and the email code are in, the
  sign-out work is in #100 and #103, and nobody has said in the issue which
  further methods are wanted.
- No logic changed, so no new unit tests.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device:
  - With an account that is in no lobby (a new one, or leave or delete your
    lobbies): the hub shows the aqua bubble with a white party popper,
    centred in the "Your Lobbies" pane, and the two lines under it are
    readable.
  - Large text (Settings, Accessibility): the lines wrap and nothing is cut
    off.
  - With a lobby in the list: nothing changed.
- Backlog: nothing to tick; the work is tracked in issue #71.
