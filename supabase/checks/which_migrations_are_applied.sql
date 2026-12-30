-- Which files of supabase/migrations/ have been run against this database?
-- (backlog Q24)
--
-- The files are run by hand in the SQL editor, so Supabase's own list of
-- migrations knows nothing about them. Paste this whole file into the
-- Supabase SQL editor and run it. The answer is one line per file:
--
--   applied                      everything the file makes is there
--   not applied                  nothing of it is there
--   IN PART: run the file again  some of it is there. Either the file was
--                                changed after it was run, or a file that was
--                                run later undid a part of it. Every file is
--                                safe to run more than once.
--
-- The column looked_at says what the answer rests on.
--
-- THIS FILE CHANGES NOTHING and can be run as often as wanted. It is a single
-- SELECT. It reads the database's catalogue only: the names of tables,
-- columns, rules (policies), functions and their text, triggers, indexes,
-- the Realtime publication and who holds which right. It reads no row of
-- any table of the app, so no user data.
--
-- What it cannot see:
--   * whether the pg_cron jobs are scheduled (the cron.schedule lines at the
--     end of 20261113110000 and 20261206110000). Look under Integrations >
--     Cron in the dashboard.
--   * a file that only replaces a function is recognised by a few words that
--     only its version of the function has. If someone edits the function by
--     hand, the answer may be wrong.
--
-- Every pull request that adds a file to supabase/migrations/ adds one line
-- for it here, in the list "checks" below, and says in the pull request how
-- the line was tried.

with
-- The text of a function of schema public, by its full signature; no row
-- when it does not exist.
fn as (
  select p.oid, p.prosrc
  from pg_catalog.pg_proc p
  where p.pronamespace = 'public'::regnamespace
),
pol as (
  select tablename, policyname,
         coalesce(qual, '') as using_text,
         coalesce(with_check, '') as check_text
  from pg_catalog.pg_policies
  where schemaname = 'public'
),
trg as (
  select c.relname as tablename, t.tgname
  from pg_catalog.pg_trigger t
  join pg_catalog.pg_class c on c.oid = t.tgrelid
  where c.relnamespace = 'public'::regnamespace
    and not t.tgisinternal
),
con as (
  select c.relname as tablename, k.conname
  from pg_catalog.pg_constraint k
  join pg_catalog.pg_class c on c.oid = k.conrelid
  where c.relnamespace = 'public'::regnamespace
),
col as (
  select c.relname as tablename, a.attname
  from pg_catalog.pg_attribute a
  join pg_catalog.pg_class c on c.oid = a.attrelid
  where c.relnamespace = 'public'::regnamespace
    and a.attnum > 0
    and not a.attisdropped
),
pub as (
  select tablename
  from pg_catalog.pg_publication_tables
  where pubname = 'supabase_realtime'
    and schemaname = 'public'
),
-- Tables and views of schema public on which a signed-out client (role anon)
-- holds any right.
anon_tables as (
  select c.relname
  from pg_catalog.pg_class c
  where c.relnamespace = 'public'::regnamespace
    and c.relkind in ('r', 'p', 'v', 'm')
    and pg_catalog.has_table_privilege(
      'anon', c.oid, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER'
    )
),
-- One line per file: every part of it is there / some part of it is there.
checks (file, every_part, some_part, looked_at) as (
  values
  (
    '20261112110000_fix_close_expired_motions_tally.sql',
    exists (select 1 from fn where oid = to_regprocedure('public.close_expired_motions(uuid)')
            and prosrc ~ 'select count\(\*\)\s+from public\.motion_votes'),
    exists (select 1 from fn where oid = to_regprocedure('public.close_expired_motions(uuid)')
            and prosrc ~ 'select count\(\*\)\s+from public\.motion_votes'),
    'close_expired_motions counts the ayes in a query of their own'
  ),
  (
    '20261113110000_clear_stale_member_locations.sql',
    to_regprocedure('public.clear_stale_member_locations(interval)') is not null,
    to_regprocedure('public.clear_stale_member_locations(interval)') is not null,
    'the function clear_stale_member_locations exists (its cron job is not looked at)'
  ),
  (
    '20261115110000_create_lobby_events.sql',
    to_regclass('public.lobby_events') is not null
      and exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_select_member')
      and exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_insert_member')
      and exists (select 1 from trg where tablename = 'lobby_events' and tgname = 'trg_set_lobby_event_created_at'),
    to_regclass('public.lobby_events') is not null,
    'the table lobby_events with its two rules and its trigger'
  ),
  (
    '20261125110000_allow_made_it_home_after_closing.sql',
    exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_insert_member'
            and check_text ~ 'closed\.kind|lobby_closed_recently'),
    exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_insert_member'
            and check_text ~ 'closed\.kind|lobby_closed_recently'),
    'the insert rule of lobby_events lets "made it home" in after closing (this file''s wording, or the one of 20261206100000 that replaces it)'
  ),
  (
    '20261127110000_drinks_volume_abv_limits.sql',
    exists (select 1 from con where tablename = 'drinks' and conname = 'drinks_volume_abv_within_limits'),
    exists (select 1 from con where tablename = 'drinks' and conname = 'drinks_volume_abv_within_limits'),
    'the check drinks_volume_abv_within_limits on drinks'
  ),
  (
    '20261127120000_join_and_create_lobby_functions.sql',
    to_regprocedure('public.join_lobby(text,text)') is not null
      and exists (select 1 from fn where oid = to_regprocedure('public.create_lobby(text,text,text)')
                  and prosrc ~ 'lower\(v_code\)\s+and\s+l\.is_active'),
    to_regprocedure('public.join_lobby(text,text)') is not null
      or to_regprocedure('public.create_lobby(text,text,text)') is not null,
    'join_lobby(code, nickname) and create_lobby(name, code, nickname) exist, and create_lobby is the version of 2026-12-15 (a code is taken only while its lobby is open). IN PART means: run before that date'
  ),
  (
    '20261129110000_leave_lobby_and_own_drink_rules.sql',
    exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_update_own_recent')
      and exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_delete_own_recent')
      and exists (select 1 from pol where tablename = 'lobby_members' and policyname = 'lobby_members_delete_self')
      and exists (select 1 from trg where tablename = 'lobby_members' and tgname = 'trg_remove_member_data_on_leave'),
    exists (select 1 from pol where tablename = 'lobby_members' and policyname = 'lobby_members_delete_self')
      or exists (select 1 from trg where tablename = 'lobby_members' and tgname = 'trg_remove_member_data_on_leave'),
    'the rules drinks_update_own_recent, drinks_delete_own_recent and lobby_members_delete_self, and the trigger trg_remove_member_data_on_leave'
  ),
  (
    '20261130110000_motion_results_by_database_only.sql',
    exists (select 1 from pol where tablename = 'motions' and policyname = 'motions_mark_announced')
      and not exists (select 1 from pol where tablename = 'motions' and policyname = 'motions_update_member')
      and not pg_catalog.has_table_privilege('authenticated', to_regclass('public.motions'), 'UPDATE'),
    exists (select 1 from pol where tablename = 'motions' and policyname = 'motions_mark_announced'),
    'the rule motions_mark_announced is there, motions_update_member is gone, and signed-in clients may no longer update whole rows of motions'
  ),
  (
    '20261204110000_no_rights_for_signed_out_clients.sql',
    not exists (select 1 from anon_tables)
      and exists (select 1 from fn where oid = to_regprocedure('public.close_expired_motions(uuid)')
                  and prosrc ~ 'caller uuid := auth\.uid\(\)'),
    exists (select 1 from fn where oid = to_regprocedure('public.close_expired_motions(uuid)')
            and prosrc ~ 'caller uuid := auth\.uid\(\)'),
    'the role anon holds no right on any table of schema public, and close_expired_motions asks who is calling. IN PART means: a table made later gave anon rights again'
  ),
  (
    '20261206100000_fix_lobby_events_insert_rule.sql',
    to_regprocedure('public.lobby_closed_recently(uuid,interval)') is not null
      and exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_insert_member'
                  and check_text ~ 'lobby_closed_recently'),
    to_regprocedure('public.lobby_closed_recently(uuid,interval)') is not null
      or exists (select 1 from pol where tablename = 'lobby_events' and policyname = 'lobby_events_insert_member'
                 and check_text ~ 'lobby_closed_recently'),
    'the function lobby_closed_recently exists and the insert rule of lobby_events uses it'
  ),
  (
    '20261206110000_close_run_out_lobbies.sql',
    to_regprocedure('public.close_run_out_lobbies(interval,interval)') is not null,
    to_regprocedure('public.close_run_out_lobbies(interval,interval)') is not null,
    'the function close_run_out_lobbies exists (its cron job is not looked at)'
  ),
  (
    '20261208110000_realtime_for_drinks_events_motions.sql',
    (select count(*) from pub where tablename in ('drinks', 'lobby_events', 'motions')) = 3,
    exists (select 1 from pub where tablename in ('drinks', 'lobby_events', 'motions')),
    'drinks, lobby_events and motions are in the publication supabase_realtime'
  ),
  (
    '20261215100000_drinks_insert_open_lobby_and_time.sql',
    exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_insert_own_open_lobby')
      and not exists (select 1 from pol where tablename = 'drinks' and policyname = 'user inserts own drinks'),
    exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_insert_own_open_lobby'),
    'the rule drinks_insert_own_open_lobby is there and "user inserts own drinks" is gone'
  ),
  (
    '20261215110000_invite_code_free_after_closing.sql',
    to_regclass('public.ux_lobbies_invite_code_active') is not null
      and not exists (select 1 from con where tablename = 'lobbies' and conname = 'lobbies_invite_code_key'),
    -- The index was there before the file; only the constraint going tells.
    to_regclass('public.ux_lobbies_invite_code_active') is not null
      and not exists (select 1 from con where tablename = 'lobbies' and conname = 'lobbies_invite_code_key'),
    'the constraint lobbies_invite_code_key is gone (the index ux_lobbies_invite_code_active, which stays, was there before)'
  ),
  (
    '20261216100000_one_open_motion_per_lobby.sql',
    to_regclass('public.motions_one_active_per_lobby') is not null,
    to_regclass('public.motions_one_active_per_lobby') is not null,
    'the index motions_one_active_per_lobby'
  ),
  (
    '20261216110000_drinks_created_at_for_edit_window.sql',
    exists (select 1 from col where tablename = 'drinks' and attname = 'created_at')
      and exists (select 1 from trg where tablename = 'drinks' and tgname = 'trg_drinks_keep_created_at')
      and exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_update_own_recent'
                  and using_text ~ 'created_at')
      and exists (select 1 from pol where tablename = 'drinks' and policyname = 'drinks_delete_own_recent'
                  and using_text ~ 'created_at'),
    exists (select 1 from col where tablename = 'drinks' and attname = 'created_at'),
    'the column drinks.created_at, the trigger trg_drinks_keep_created_at, and the two rules for one''s own drinks go by created_at. IN PART means: 20261129110000 was run after this file and put the older rules back'
  ),
  (
    '20261230110000_limit_failed_join_attempts.sql',
    to_regclass('public.join_attempts') is not null
      and exists (select 1 from fn where oid = to_regprocedure('public.join_lobby(text,text)')
                  and prosrc ~ 'public\.join_attempts'),
    to_regclass('public.join_attempts') is not null,
    'the table join_attempts exists and join_lobby counts wrong codes in it. IN PART means: 20261127120000 was run after this file and put the older join_lobby back'
  )
)
select
  file,
  case
    when every_part then 'applied'
    when some_part then 'IN PART: run the file again'
    else 'not applied'
  end as state,
  looked_at
from checks
order by file;
