-- One open motion per lobby (backlog B40, database part).
--
-- "One active motion at a time" was only checked on the phone: the lobby
-- screen looks at its own list of motions, which can be 30 seconds old, and
-- the rule for new rows (motions_insert_member) only asks for membership of
-- an open lobby. Two members who each propose a place within the same half
-- minute both succeed. Every phone then shows only the newer motion; the
-- older one can be voted on by nobody and fails when its voting time is over.
--
-- This file does two things, in one transaction:
--
--   1. Lobbies that have more than one open motion right now keep the newest
--      one (the one the phones show). The older ones are closed as not passed,
--      which is how they would end anyway. Their votes are kept.
--   2. A unique index on public.motions (lobby_id) for rows whose status is
--      'active'. From then on the database refuses a second open motion for a
--      lobby with a unique violation (code 23505). Closed motions are not
--      limited.
--
-- "Open" here is the column status, exactly as in the app (LobbyMotion.isActive)
-- and in the vote rules. A motion whose voting time has passed stays 'active'
-- until close_expired_motions is called, which the lobby screen does at every
-- refresh, and it blocks a new motion until then in the app as well, so the
-- index refuses nothing that the app lets through, except the second of two
-- proposals sent at nearly the same time.
--
-- What a phone shows when it is the second: the current app version says
-- "Couldn't create the motion." and shows the other member's motion at its
-- next refresh. A later app version answers "There is already an active
-- motion." and reloads at once (B40, app part).
--
-- The functions that close motions (close_expired_motions and the trigger
-- close_motion_when_all_members_voted) only ever turn 'active' into 'closed',
-- so they cannot run into the index. It can be run before or after the other
-- files that are waiting.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

begin;

-- No new motion between the tidying and the index.
lock table public.motions in share row exclusive mode;

update public.motions m
set status = 'closed',
    passed = false,
    resolved_at = coalesce(m.resolved_at, now())
where m.status = 'active'
  and exists (
    select 1
    from public.motions newer
    where newer.lobby_id = m.lobby_id
      and newer.status = 'active'
      and (newer.created_at, newer.id) > (m.created_at, m.id)
  );

create unique index if not exists motions_one_active_per_lobby
on public.motions (lobby_id)
where status = 'active';

commit;
