-- An invite code is free again once its lobby has closed (backlog B38).
--
-- public.lobbies has two rules about invite codes (supabase/schema.sql,
-- sections 2 and 3):
--
--   lobbies_invite_code_key          no two lobbies with the same code, ever,
--                                    closed ones included
--   ux_lobbies_invite_code_active    no two OPEN lobbies with the same code
--
-- The first makes every code a one-time word: friends who used "beer" last
-- Friday cannot use it this Friday, and a code that strangers used once is
-- refused with "Couldn't create the lobby" and no word about the code,
-- because the app cannot see other people's closed lobbies. The second rule
-- is the one that was meant, and it is enough: joining looks at open lobbies
-- only.
--
-- This file drops the first rule and keeps the second. No row is changed.
--
-- A lobby older than 24 hours that nobody has closed still counts as open,
-- and keeps its code, until 20261206110000_close_run_out_lobbies.sql (B29) is
-- applied and its job runs.
--
-- create_lobby in 20261127120000_join_and_create_lobby_functions.sql (S11)
-- was changed on 2026-12-15 to look at open lobbies only as well. If that
-- file was applied before that day, run it once more.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

alter table public.lobbies
  drop constraint if exists lobbies_invite_code_key;

-- The rule that stays. It exists on the live project; this line only makes
-- sure of it, so that the table is never without any rule.
create unique index if not exists ux_lobbies_invite_code_active
  on public.lobbies using btree (invite_code)
  where (is_active = true);
