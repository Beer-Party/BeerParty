-- Motion results are written by the database only (backlog S4, step 2 of 2).
--
-- Until now the policy motions_update_member let every member of a lobby
-- change every column of every motion in that lobby: the result (status,
-- passed), the destination, the times. Since step 1 the app no longer writes
-- a result; it asks the database to decide (close_expired_motions). The only
-- thing the app still writes into public.motions is notified_at, once, when
-- it announces a motion that passed ("Motion time: Head towards ...").
--
-- After this file a member can do exactly that and nothing else:
--
--   1. The trigger function close_motion_when_all_members_voted, which closes
--      a motion at the moment the last member votes, now runs with the rights
--      of its owner (security definer). It ran as the voter and needed the
--      voter's right to update motions, which is taken away below. Its rule
--      is unchanged: passed means more than two thirds of the members voted
--      aye.
--   2. Signed-in users may update only the column notified_at of
--      public.motions (column privilege). Signed-out clients may update
--      nothing.
--   3. The policy motions_update_member is replaced by motions_mark_announced:
--      a member may set notified_at on a motion of their lobby that is
--      closed, passed, due (one minute of slack for a phone whose clock is
--      ahead) and not announced yet. So it can be set once and not cleared.
--      As a side effect, when two phones announce in the same second only
--      the first write changes a row, and the app already posts the
--      "Motion time" message only when its write changed one.
--
-- close_expired_motions is security definer already and is not changed.
--
-- WHEN TO APPLY: once every phone that is still used has an app version that
-- contains step 1 (pull request #80, merged 2026-11-29). An older version
-- writes the result itself; after this file that write is refused
-- ("permission denied for table motions") and such a phone no longer closes
-- motions whose voting time ran out. Motions closed by the last vote keep
-- working on every version.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

create or replace function public.close_motion_when_all_members_voted()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  member_count int;
  vote_count int;
  aye_count int;
  passed_result boolean;
begin
  select count(*) into member_count
  from public.lobby_members lm
  where lm.lobby_id = new.lobby_id;

  select count(*) into vote_count
  from public.motion_votes mv
  where mv.motion_id = new.motion_id;

  if member_count <= 0 or vote_count < member_count then
    return new;
  end if;

  select count(*) into aye_count
  from public.motion_votes mv
  where mv.motion_id = new.motion_id
    and mv.vote = 'aye';

  passed_result := (aye_count::numeric / member_count::numeric) > (2.0 / 3.0);

  update public.motions m
  set status = 'closed',
      passed = passed_result,
      resolved_at = coalesce(m.resolved_at, now())
  where m.id = new.motion_id
    and m.status = 'active';

  return new;
end;
$$;

-- It is a trigger function; nobody needs to call it.
revoke all on function public.close_motion_when_all_members_voted() from public, anon, authenticated;

-- Only notified_at may be written by a signed-in user.
revoke update on public.motions from anon, authenticated;
grant update (notified_at) on public.motions to authenticated;

drop policy if exists motions_update_member on public.motions;
drop policy if exists motions_mark_announced on public.motions;

create policy motions_mark_announced
on public.motions
for update
to authenticated
using (
  status = 'closed'
  and passed is true
  and notified_at is null
  and target_at <= now() + interval '1 minute'
  and exists (
    select 1
    from public.lobby_members lm
    where lm.lobby_id = motions.lobby_id
      and lm.user_id = auth.uid()
  )
)
with check (
  notified_at is not null
  and exists (
    select 1
    from public.lobby_members lm
    where lm.lobby_id = motions.lobby_id
      and lm.user_id = auth.uid()
  )
);
