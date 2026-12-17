-- The 15 minutes for "Edit" and "Delete" count from when a drink was added,
-- not from when it was drunk (backlog U19, step 1 of 2).
--
-- public.drinks had no column for when a row was added. The app and the
-- rules of 20261129110000_leave_lobby_and_own_drink_rules.sql (B27) therefore
-- count the 15 minutes from consumed_at, the time the drink was drunk. A
-- drink added with "When: 15 minutes ago" or earlier can never be corrected,
-- not even a second after adding it: a slip (0.5 l typed as 5, the same drink
-- added twice) stays in the user's BAC and on everybody's graph for the night.
--
-- This file:
--
--   1. Adds drinks.created_at, set by the database. Rows that are already
--      there get their consumed_at, so nothing that is closed for editing
--      today opens again.
--   2. Adds a trigger that sets created_at to now() on every new row and
--      keeps it as it is on every update, whatever the client sends. A phone
--      with a wrong clock, or a modified app, can therefore neither shorten
--      nor lengthen its own 15 minutes.
--   3. Writes the two rules of B27 again, drinks_update_own_recent and
--      drinks_delete_own_recent, with created_at in place of consumed_at.
--      Everything else in them is unchanged: the user's own drink, in an open
--      lobby, not a system-event row. If B27's file has not been applied the
--      two rules are created here, so "Edit Drink" and deleting a drink start
--      to work with this file alone ("Leave Lobby" still needs B27's file).
--
-- ORDER: run 20261129110000_leave_lobby_and_own_drink_rules.sql first if it
-- is still waiting. That file drops and creates the same two rules with
-- consumed_at; run after this one it would put the old rules back (nothing
-- breaks, but backdated drinks are closed for editing again). In that case
-- run this file once more.
--
-- The current app needs no change and loses nothing: it still asks, on top
-- of these rules, for consumed_at within 15 minutes, and a drink is never
-- added before it was drunk. The app starts to use created_at in step 2,
-- after this file has been applied.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

begin;

-- 1. The column ---------------------------------------------------------------

alter table public.drinks add column if not exists created_at timestamp with time zone;

-- Only on the first run: later every row has a value.
update public.drinks set created_at = consumed_at where created_at is null;

alter table public.drinks alter column created_at set default now();
alter table public.drinks alter column created_at set not null;

-- 2. Only the database sets it ------------------------------------------------

create or replace function public.drinks_keep_created_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    new.created_at := now();
  else
    new.created_at := old.created_at;
  end if;
  return new;
end;
$$;

-- It is a trigger function; nobody needs to call it.
revoke all on function public.drinks_keep_created_at() from public;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'anon') then
    revoke all on function public.drinks_keep_created_at() from anon;
  end if;
  if exists (select 1 from pg_roles where rolname = 'authenticated') then
    revoke all on function public.drinks_keep_created_at() from authenticated;
  end if;
end;
$$;

drop trigger if exists trg_drinks_keep_created_at on public.drinks;

create trigger trg_drinks_keep_created_at
before insert or update on public.drinks
for each row execute function public.drinks_keep_created_at();

-- 3. The two rules, counting from created_at ----------------------------------

drop policy if exists drinks_update_own_recent on public.drinks;

create policy drinks_update_own_recent
on public.drinks
as permissive
for update
to authenticated
using (
  user_id = auth.uid()
  and created_at >= now() - interval '15 minutes'
  and left(coalesce(name, ''), 2) <> '__'
  and exists (
    select 1
    from public.lobbies l
    where l.id = drinks.lobby_id
      and l.is_active = true
  )
)
with check (
  -- The row as it is after the edit: still the user's own, still in a lobby
  -- they belong to, and not turned into a system-event row. created_at
  -- cannot have changed (the trigger above).
  user_id = auth.uid()
  and public.is_lobby_member(lobby_id, auth.uid())
  and left(coalesce(name, ''), 2) <> '__'
);

drop policy if exists drinks_delete_own_recent on public.drinks;

create policy drinks_delete_own_recent
on public.drinks
as permissive
for delete
to authenticated
using (
  user_id = auth.uid()
  and created_at >= now() - interval '15 minutes'
  and left(coalesce(name, ''), 2) <> '__'
  and exists (
    select 1
    from public.lobbies l
    where l.id = drinks.lobby_id
      and l.is_active = true
  )
);

commit;
