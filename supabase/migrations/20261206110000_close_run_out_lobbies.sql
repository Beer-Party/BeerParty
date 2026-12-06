-- Close lobbies that are older than 24 hours, from the database (backlog B29,
-- database part).
--
-- A lobby runs out 24 hours after it was made. Until now only the app acted
-- on that, and only the host's phone may write is_active = false
-- (creator_can_update_own_lobby_is_active). So a lobby stays "open" in the
-- database until the host happens to open it: the database goes on accepting
-- drinks and motions for it, its invite code stays taken, and nobody writes
-- the lobby_closed event, without which lobby_events refuses "made it home"
-- once the lobby is marked closed.
--
-- close_run_out_lobbies() does two things each time it runs:
--
--   1. Every lobby that is still open and older than p_lifetime (24 hours)
--      is set to is_active = false.
--   2. Every closed lobby that ran out less than p_note_window (5 hours) ago
--      and has no closing note yet gets its lobby_closed event, in the name
--      of the lobby's creator. That includes a lobby which the host's phone
--      marked closed a moment before this function ran.
--
-- The 5-hour limit in step 2 is the app's own window after closing ("Made it
-- home" and live updates). The time of an event is always the moment it is
-- written (trigger trg_set_lobby_event_created_at), so a note written days
-- late would open that window again in a lobby that ended long ago. A lobby
-- that ran out more than 5 hours ago is therefore only closed, without a
-- note; the app then takes "made + 24 hours" as its closing time.
--
-- A lobby closed with "Closing Time" is left alone: it already has its note
-- (in lobby_events, or as the older "__closed__:" row in drinks, which is
-- checked too, so a second, later closing time is never written).
--
-- It returns the number of lobbies it closed in step 1.
--
-- The function is not callable from the app: execute is revoked from the
-- client roles, so it runs only from the SQL editor, the service role or a
-- scheduled job.
--
-- Needs 20261115110000_create_lobby_events.sql (applied 2026-11-26). Not
-- applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.
--
-- On its own this file only creates the function. To have it run every 15
-- minutes, also run the block at the bottom once (pg_cron is already on if
-- the job for clear_stale_member_locations was scheduled).

create or replace function public.close_run_out_lobbies(
  p_lifetime interval default interval '24 hours',
  p_note_window interval default interval '5 hours'
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  closed_count int;
begin
  update public.lobbies
  set is_active = false
  where is_active = true
    and created_at < now() - p_lifetime;

  get diagnostics closed_count = row_count;

  insert into public.lobby_events (lobby_id, user_id, kind)
  select l.id, l.created_by, 'lobby_closed'
  from public.lobbies l
  where l.is_active = false
    and l.created_at < now() - p_lifetime
    and l.created_at >= now() - p_lifetime - p_note_window
    and not exists (
      select 1
      from public.lobby_events e
      where e.lobby_id = l.id
        and e.kind = 'lobby_closed'
    )
    and not exists (
      select 1
      from public.drinks d
      where d.lobby_id = l.id
        and left(d.name, 11) = '__closed__:'
    )
  on conflict do nothing;

  return closed_count;
end;
$$;

revoke all on function public.close_run_out_lobbies(interval, interval) from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on function public.close_run_out_lobbies(interval, interval) from anon;
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    revoke all on function public.close_run_out_lobbies(interval, interval) from authenticated;
  end if;
end;
$$;

-- Run once by an owner: close run-out lobbies every 15 minutes.
-- create extension if not exists pg_cron;
-- select cron.schedule(
--   'close-run-out-lobbies',
--   '*/15 * * * *',
--   $$select public.close_run_out_lobbies();$$
-- );
