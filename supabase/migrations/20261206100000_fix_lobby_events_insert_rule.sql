-- Let rows into lobby_events again: the insert rule looked at its own table
-- and Postgres refuses every insert because of that (backlog B5).
--
-- 20261125110000_allow_made_it_home_after_closing.sql (U12, applied
-- 2026-11-26) added to the insert rule: "... or the lobby has a lobby_closed
-- event from the last 5 hours". That is a query on lobby_events inside a rule
-- of lobby_events. Postgres does not work that out per row; it refuses the
-- whole statement while planning it:
--
--   ERROR: infinite recursion detected in policy for relation "lobby_events"
--
-- and it does so for every kind of event, also in an open lobby. Since that
-- day no signed-in user has been able to add a row: not "made it home", not
-- "lobby closed", not "motion due". Nobody saw it because the app (B5 step
-- 3a) still writes the older "__...__:" rows in drinks as well and treats the
-- new write as best effort. The table is empty.
--
-- The fix: the question "was this lobby closed in the last 5 hours?" moves
-- into a small function that runs with the owner's rights, so the rule no
-- longer reads its own table. The function answers only for a lobby the
-- caller is a member of, and only signed-in users may call it.
--
-- The rule itself says exactly what it said before:
--   made_it_home  any member, for themselves, while the lobby is open, or
--                 within 5 hours of the lobby's lobby_closed event
--   lobby_closed  the lobby's creator, once the lobby is closed; once per
--                 lobby (unique index)
--   motion_due    any member, for a motion of this lobby that passed; once
--                 per motion (unique index)
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor
-- (or `supabase db push`). Safe to run more than once.

create or replace function public.lobby_closed_recently(
  p_lobby_id uuid,
  p_window interval default interval '5 hours'
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.lobby_events closed
    where closed.lobby_id = p_lobby_id
      and closed.kind = 'lobby_closed'
      and closed.created_at > now() - p_window
  )
  and exists (
    select 1
    from public.lobby_members lm
    where lm.lobby_id = p_lobby_id
      and lm.user_id = auth.uid()
  );
$$;

revoke all on function public.lobby_closed_recently(uuid, interval) from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on function public.lobby_closed_recently(uuid, interval) from anon;
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    grant execute on function public.lobby_closed_recently(uuid, interval) to authenticated;
  end if;
end;
$$;

drop policy if exists lobby_events_insert_member on public.lobby_events;
create policy lobby_events_insert_member
on public.lobby_events
for insert
to authenticated
with check (
  user_id = auth.uid()
  and exists (
    select 1
    from public.lobby_members lm
    where lm.lobby_id = lobby_events.lobby_id
      and lm.user_id = auth.uid()
  )
  and (
    (
      kind = 'made_it_home'
      and (
        exists (
          select 1
          from public.lobbies l
          where l.id = lobby_events.lobby_id
            and l.is_active = true
        )
        or public.lobby_closed_recently(lobby_events.lobby_id)
      )
    )
    or (
      kind = 'lobby_closed'
      and exists (
        select 1
        from public.lobbies l
        where l.id = lobby_events.lobby_id
          and l.created_by = auth.uid()
          and l.is_active = false
      )
    )
    or (
      kind = 'motion_due'
      and exists (
        select 1
        from public.motions m
        where m.id = lobby_events.motion_id
          and m.lobby_id = lobby_events.lobby_id
          and m.passed = true
      )
    )
  )
);
