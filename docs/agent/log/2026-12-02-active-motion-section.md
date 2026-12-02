# 2026-12-02: Q2 part 13, the "Active Motion" pane as its own view

- Q2 splits `LobbyView.swift` one part per run. This part: the pane that
  shows while a motion is open for voting (where it goes, who proposed it,
  when voting closes, the count, and "Aye" / "Neigh" or "You already
  voted.").
- New `ActiveMotionSection`: draws the pane from the motion, the current
  user's id and the motion a vote is on its way for. The lines moved
  unchanged; the check "has this user voted" is a small property of the
  view now.
- `LobbyView` keeps the work: choosing the active motion, sending the vote
  (`castMotionVote`), the status line. The file goes from 1,862 to 1,834
  lines on `main`.
- Nothing should look or behave differently.
- View code only, so no new unit tests (as parts 8, 9 and 12).
- Other open pull requests on the same file: #99 (part 12, the header) ends
  three lines above where this one starts, and #94 (part 11) is some 300
  lines further down. Checked with trial merges of this branch with each
  and with both, in both orders: no conflict.
- What is left of Q2: the graph and the map are still drawn inside
  `LobbyView`, and the state and the loading code could move into a view
  model. One part per run as before.
- Verified: build and unit tests in CI.
- Human check on a device (two phones in one open lobby):
  - Propose a motion: the "Active Motion" pane appears on both with the
    destination, the proposer and the count.
  - "Aye" on one phone: the button says "Voting..." for a moment, then the
    pane says "You already voted." and the count goes up.
  - "Neigh" on the other: the motion closes and the pane goes away.
- Backlog: **not edited in this pull request.** The line "Part 13" belongs
  under "Part 11" and "Part 12"; #94 adds the first and is not merged yet,
  and writing below it here would make the pull requests collide in
  `BACKLOG.md`. A later run adds the lines for parts 12 and 13 once #94 is
  merged. Q2 itself stays open.
