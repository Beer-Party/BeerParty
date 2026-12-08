-- Let the app hear about new drinks, events and motions at once (backlog Q8,
-- step 1).
--
-- Today every phone asks the database every 30 seconds whether something
-- changed. Supabase Realtime can tell the phones instead, but only about
-- tables that are in the publication "supabase_realtime", and on this
-- project that publication is empty (checked 2026-12-08). This file puts
-- three tables in it:
--
--   drinks        a drink added, corrected or deleted
--   lobby_events  "made it home", "lobby closed", "motion due"
--   motions       a new motion, and its result
--
-- Nothing changes for users until an app version listens (Q8 step 2). The
-- 30-second questions stay as they are, also afterwards, as the fallback.
--
-- Who gets to hear what: for a new or changed row, Realtime applies the
-- table's SELECT row rules to each listener, so a phone only hears about
-- rows it could also read, that is rows of lobbies its user is a member of.
-- A listener must be signed in (the file of 2026-12-04 takes all table
-- rights from signed-out clients; until it is applied, the row rules alone
-- do that).
--
-- Deleted rows are different, and that decided which tables are here.
-- Postgres cannot check a row rule against a row that is gone, so Realtime
-- sends the primary key of every deleted row to every signed-in listener of
-- that table, whatever lobby they are in. For these three tables the key
-- is the row's own random id, which says nothing to someone who never saw
-- the row. For lobby_members, member_state, lobby_member_bac_params and
-- motion_votes the key contains the user's id (and the lobby's or the
-- motion's), so a deleted row would tell every listener "this user was in
-- this lobby". Those four are left out on purpose: the member list, the
-- live locations and the votes keep being asked for on the timers. profiles
-- and lobbies are left out for the same reason and because nothing on the
-- lobby screen needs them live.
--
-- The tables keep their default "replica identity" (primary key only), so
-- a delete or an update never carries the old row's contents.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor
-- (or `supabase db push`). Safe to run more than once, and in any order with
-- the other files that are waiting.

do $$
declare
  wanted text;
begin
  -- Every Supabase project has this publication; a plain Postgres (a local
  -- test database) does not.
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;

  foreach wanted in array array['drinks', 'lobby_events', 'motions'] loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = wanted
    ) then
      execute format('alter publication supabase_realtime add table public.%I', wanted);
    end if;
  end loop;
end;
$$;

-- To check afterwards (expects exactly the three tables above, unless others
-- were added by hand in the dashboard):
--
--   select schemaname, tablename
--   from pg_publication_tables
--   where pubname = 'supabase_realtime'
--   order by 1, 2;
--
-- To undo:
--
--   alter publication supabase_realtime drop table
--     public.drinks, public.lobby_events, public.motions;
