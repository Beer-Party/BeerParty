# 2026-12-23: one new backlog item, and where the waiting migrations stand

- Why: one piece of work could be started today (Q2 part 27, #189).
  Everything else that is unticked on `main` waits for an owner (S2,
  S6, S7, S9, S14 step 2, S17, S19, U6, U14, B27, the swipe case of
  B43), for a migration file to be applied (S4, S11 step 1b, B5 step
  4, B29, Q8 step 2, U19's app step), for one of those (Q12), or is in
  an open pull request (U20 #177, Q19 #178, U21 #179, Q18 #180, S18
  #181, Q2 parts 23 to 26 #182 #183 #185 #187). S20, Q20 and U22 exist
  only in #184, B45, B46, Q21, Q22 and U23 only in #186, Q23, U24 and
  U25 only in #188; they are not started before they are on `main`.
  No `agent-queue` issue is open. The twelve open `agent` pull
  requests needed no repair: all green, no conflict, no comment.
  Nothing has been merged since 2026-12-18.
- The database, read only (names of rules, functions, columns, the
  publication and the rights of `anon`; no rows): none of the twelve
  files in section 0 has been applied. `drinks` has no `created_at`,
  no table is in the Realtime publication, `drinks` has no UPDATE or
  DELETE rule, `lm_insert_self` and `motions_update_member` are still
  there, `join_lobby` and `create_lobby` exist only in their old
  one-argument forms, and `anon` still holds every right on every
  table. The project is active, not paused.
- Changed in `BACKLOG.md`:
  - Section 0 has a dated paragraph at its head: all twelve files are
    merged and none is applied (the lines below it still say "waiting
    once its pull request is merged", which was true when each was
    written), and one order to run them in. The order is the order of
    the file names. It was checked against the twelve lines of section
    0 and the header of each of the twelve files: the only "before"
    among them is B27's file before U19's
    (`20261129110000` before `20261216110000`), which the names give;
    `20261127120000` on `main` already is the version of 2026-12-15;
    every file says it is safe to run more than once. The two things
    an order cannot say (hold S4's file back until old app versions
    are gone; schedule B29's job) are named. The twelve lines
    themselves are untouched.
  - **Q24** (new, in front of Q12): a read-only check file that tells
    an owner, one line per migration file, whether it has been
    applied. Today that takes reading the database's catalogue by
    hand, which the agent did on 2026-12-18 and again today.
- One item, not five. The whole app has been read four times since
  2026-12-16 (#176, #184, #186, #188) and eleven items from those
  reads are still waiting in open pull requests. Read again today:
  the drink requests and the BAC values in `LobbyBackendService`,
  `LobbyEventFeed`, the load, refresh and announcement functions of
  `LobbyView`, `MadeItHomeSharing`, `LobbyStatusBanner`, the
  accessibility labels of all views, the CI workflow, the README and
  the headers and grants of all twelve waiting migration files.
  Looked at and not added:
  - `insertDrink` makes up a drink with a new random id when the
    database answers an insert without the row. No rule in the
    database could make that happen today (a member may read the
    lobby's drinks), and the two-minute reload would replace it.
  - `fetchNewDrinks` sends its cursor with three digits of a second
    while the database keeps six. The app and the Lock Screen
    buttons send a drink's time with three digits or none, so the
    newest row is not fetched again; and if it were, it is left out
    as already shown.
- Where Q24 stands: in front of Q12, about 28 lines above the nearest line
  that an open pull request changes (#188 at Q15). This branch was
  merged with all thirteen open branches (#189 included) in a scratch
  copy without conflict.
- Only `BACKLOG.md` and this file change. No code, no tests.
- Verified: CI runs on the pull request, but nothing in it builds
  differently.
- What a human must do: run the waiting files (section 0 says how and
  in which order) and tick them; read Q24 and delete, reorder or tag
  it as you see fit.
