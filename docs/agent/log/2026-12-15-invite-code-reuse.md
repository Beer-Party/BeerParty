# 2026-12-15: B38, an invite code is free again once its lobby has closed

- The bug: `lobbies` has two rules about codes. One says "no two open
  lobbies with the same code" (an index), the other "no two lobbies
  with the same code, ever" (`lobbies_invite_code_key`). The second
  made every code a one-time word: "beer" from last Friday could not
  be used this Friday, and a code strangers once had was refused with
  "Couldn't create the lobby" and no word about the code.
- Three parts, one pull request:
  - Migration file
    `supabase/migrations/20261215110000_invite_code_free_after_closing.sql`:
    drops `lobbies_invite_code_key`, keeps the index for open lobbies.
    No row changes. Not applied; an owner runs it.
  - App: `lobbiesHolding` asks for open lobbies only, as `joinLobby`
    does. A lobby insert that the database refuses as "second row
    with that value" (code 23505, `DatabaseError.isUniqueViolation`)
    is answered with "That invite code is already in use. Pick a
    different one." instead of the general sentence.
  - `create_lobby` in the file of S11 step 1a
    (`20261127120000_join_and_create_lobby_functions.sql`, listed as
    not applied yet) looked at closed lobbies too; it now looks at
    open ones only, so the function and the app agree. If an owner
    applied that file before today, it has to be run once more (it is
    written to be run again).
- Before the migration is applied the app already behaves better: a
  code that a closed lobby holds is answered with the "already in use"
  sentence in every case. After it, the code simply works.
- Until the file of B29 is applied, a lobby older than 24 hours that
  nobody closed still counts as open and keeps its code.
- Tests: `DatabaseErrorTests` (three): the code 23505 is a unique
  violation, other codes are not, an error that is not the server's
  answer is not. The server's error type itself belongs to the
  Supabase package, which the test target does not link; that one
  line (`error as? PostgrestError`) is covered by the build only.
- Verified:
  - Build and unit tests in CI.
  - The migration on a local, throwaway Postgres 16 built from
    `supabase/schema.sql` with made-up rows (not the live project), as
    a signed-in user:

    | Insert into `lobbies` | Before | After |
    |---|---|---|
    | code of a closed lobby | refused (23505) | taken |
    | code of an open lobby | refused (23505) | refused (23505) |

    The file was run twice without an error. With the edited file of
    S11 applied as well: `create_lobby` makes a lobby with the code of
    closed lobbies and refuses the code of an open one, also in
    another case ("BEER" for "beer"), with 23505.
- Human check on a device, before the migration: make a lobby, close
  it with "Closing Time", make a new lobby with the same code: "That
  invite code is already in use. Pick a different one." After running
  the file: the same steps make the lobby, and a friend can join it
  with the code. Two open lobbies with one code are still refused.
- What a human must do: run the file in the Supabase SQL editor and
  tick its line in section 0.
- Backlog: B38 ticked; a line for the file is in section 0.
