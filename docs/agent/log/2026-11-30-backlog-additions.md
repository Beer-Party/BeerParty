# 2026-11-30: five new backlog items

- Why: the backlog is nearly used up. What is left unchecked is either
  tagged `needs-owner`, waits for an owner to apply a database file (S11
  step 1b, B27), waits for an app version to reach the phones (B5 step 4),
  or is large (Q2, Q8). The run's instructions say to read the code and add
  up to five concrete items in that case, in a pull request of their own.
- Only `docs/agent/BACKLOG.md` and this file change. No code.
- Added, each with where it is in the code or the database and a proposed
  fix:
  - S12: a client that is not signed in still holds rights on every table
    and can call the database functions. Migration file.
  - B29: the 24-hour auto-close happens only on the phone that looks, and
    only the host's phone can really close the lobby; no closing note is
    written. App and migration file.
  - Q11: `supabase_motions.sql` in the repo root is out of date and would
    undo S4 step 2 if someone ran it again.
  - Q12 (after S11 step 2): rules that say the same thing two or three
    times on six tables; one loose twin is how S11 happened.
  - U14 `needs-owner`: the four confirmations on the login screen are asked
    again at every sign-in and are not recorded anywhere.
- How they were found: reading `LobbyBackendService.swift`, `LoginView.swift`,
  `supabase/schema.sql` and the repo root, and the live list of rules and
  functions (structure only, read only; no rows were read).
- Looked at and not added: the hub and the photo upload (nothing found
  beyond S9); the BAC maths (covered by tests since Q1).
- Verified: the facts in each item were checked against the code on `main`
  and, for S12 and Q12, against the live list of rules read today. CI only
  confirms that nothing else changed.
- Human must do: read the five items; reorder, reword or delete them.
  U14 needs a decision. Nothing else.
