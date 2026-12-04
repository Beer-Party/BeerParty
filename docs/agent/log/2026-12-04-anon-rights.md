# 2026-12-04: S12, no database rights for clients that are not signed in

- Backlog item S12. The app's public key is inside the app, so anyone can
  use it to talk to the database without an account (the role `anon`).
  Read again today from the live project's catalogs (structure only, no
  rows): `anon` still holds INSERT, SELECT, UPDATE and DELETE on all the
  app's tables and may call every function. Only the row rules stand in
  the way.
- New file
  `supabase/migrations/20261204110000_no_rights_for_signed_out_clients.sql`.
  It is not applied; an owner runs it. After it:
  1. `anon` has no rights on any table or sequence in `public`.
  2. No function in `public` can be called by `anon` or through the
     built-in grant to everyone. Signed-in users keep their own grants.
  3. `close_expired_motions` only closes motions in lobbies the caller is
     a member of. Until now any signed-in user could close the due motions
     of any lobby. The SQL editor and scheduled jobs (no user) still close
     everything. The vote counting is word for word that of S3.
- Checked first, read only, as the item asks: nothing in the app or the
  widget talks to the tables signed out. Login uses only the auth service;
  every request of the Lock Screen buttons carries the user's own token
  (`AppIntent.swift`, four places); profile photos go through storage,
  which this file does not touch.
- No app change. The app calls `close_expired_motions` with its own
  lobby's id, as a member.
- Decisions:
  - A non-member who calls `close_expired_motions` gets 0, not an error,
    so no app version can start showing a new error.
  - `is_lobby_member(lobby, user)` stays callable by signed-in users: the
    row rules call it as the user. It still answers for any two ids.
  - The default rights for tables and functions made later are not
    changed (that would reach beyond this item); the file's header says
    that a later migration must take `anon`'s rights away itself.
  - `supabase/schema.sql` is left as the snapshot of 2026-11-26.
- Verified on a local, throwaway Postgres 16 built from
  `supabase/schema.sql` with made-up rows (not the live project, which is
  Postgres 17). The same script before and after the file:

  | Check | Before | After |
  |---|---|---|
  | signed out: read `lobbies` | allowed (0 rows) | permission denied |
  | signed out: `close_expired_motions()` | closed 2 motions | permission denied |
  | signed out: `is_lobby_member` | answered | permission denied |
  | signed in, not a member: close another lobby's motion | closed it | 0, motion stays open |
  | member: close own lobby's due motion | 1 | 1 |
  | member: read own lobby, add a drink, make a motion, vote (triggers run) | works | works |
  | no user (SQL editor): close all | 2 | 2 |

  The file applies twice without error, and the four files still waiting
  in section 0 apply after it without error (and it applies after them).
  CI only confirms that the app still builds; it does not run SQL.
- State of the live project today (read from the catalogs): none of the
  four older files in section 0 has been applied yet.
- Human must do:
  - Run the file in the Supabase SQL editor, any time; order with the
    other waiting files does not matter. Then tick it in section 0.
  - Afterwards, on a phone: sign in, open a lobby, add a drink, start a
    motion and vote, tap a Lock Screen button. All as before.
- Backlog: S12 ticked as written; one line added to section 0.
