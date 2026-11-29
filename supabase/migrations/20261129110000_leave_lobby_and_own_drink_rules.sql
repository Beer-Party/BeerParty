-- Rules that let "Leave Lobby", "Edit Drink" and deleting a drink really
-- happen (backlog B27).
--
-- Row level security is on for every table, and a command that has no policy
-- changes no rows, without an error. On 2026-11-26 there was no DELETE policy
-- on drinks, lobby_members, member_state and lobby_member_bac_params, and no
-- UPDATE policy on drinks (supabase/schema.sql, section 6). So:
--
--   Leave Lobby   the app's four deletes remove nothing and report success;
--                 the lobby is back in "Your Lobbies" at the next reload
--   Edit Drink    the update changes no row; the app says the 15 minutes are
--                 over, whenever it is tried
--   Delete drink  the same
--
-- This file adds three policies and one trigger:
--
--   1. drinks, UPDATE and DELETE: a user's own drink, in an open lobby, for
--      15 minutes after the drink's time. These are the rules the app already
--      applies before it sends the request (DrinkHistory.canModify). The
--      "made it home", "lobby closed" and "motion due" rows, which are stored
--      as drinks whose name starts with "__", are left out, as in the app.
--   2. lobby_members, DELETE: a user's own membership. Not for the lobby's
--      creator: the app offers the creator "Delete Lobby" instead, and a lobby
--      without its creator could be closed or deleted by nobody.
--   3. A trigger on lobby_members: when a membership row goes, that member's
--      drinks, position, BAC values and votes on motions that are still open
--      go with it, in the same transaction.
--
-- Why a trigger and not DELETE policies on the three other tables: the app
-- sends four separate deletes (drinks, member_state, lobby_member_bac_params,
-- lobby_members). With a policy on each, a connection that drops between
-- them leaves a member who is still in the lobby but has lost their drinks
-- or their BAC values. With the trigger, leaving is one step: either the
-- membership and everything that belongs to it are gone, or nothing is. The
-- app's first three deletes then remove at most the drinks of the last 15
-- minutes (policy 1) and are otherwise harmless; the fourth does the work.
-- No app change is needed. A member can also not delete their own position
-- or BAC row while staying in the lobby, which nothing in the app does.
--
-- The trigger also runs when a whole lobby is deleted (its membership rows go
-- through the foreign key) and when an account is deleted. In both cases the
-- same rows are going anyway.
--
-- Nothing is changed or removed by running this file: it only allows what
-- was silently refused. Not applied automatically. An owner runs this in the
-- Supabase SQL editor (or `supabase db push`). Safe to run more than once.

-- 1. drinks: edit and delete one's own recent drink -------------------------

drop policy if exists drinks_update_own_recent on public.drinks;

create policy drinks_update_own_recent
on public.drinks
as permissive
for update
to authenticated
using (
  user_id = auth.uid()
  and consumed_at >= now() - interval '15 minutes'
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
  -- they belong to, still within the 15 minutes, and not turned into a
  -- system-event row.
  user_id = auth.uid()
  and public.is_lobby_member(lobby_id, auth.uid())
  and consumed_at >= now() - interval '15 minutes'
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
  and consumed_at >= now() - interval '15 minutes'
  and left(coalesce(name, ''), 2) <> '__'
  and exists (
    select 1
    from public.lobbies l
    where l.id = drinks.lobby_id
      and l.is_active = true
  )
);

-- 2. lobby_members: leave a lobby --------------------------------------------

drop policy if exists lobby_members_delete_self on public.lobby_members;

create policy lobby_members_delete_self
on public.lobby_members
as permissive
for delete
to authenticated
using (
  user_id = auth.uid()
  and not exists (
    select 1
    from public.lobbies l
    where l.id = lobby_members.lobby_id
      and l.created_by = auth.uid()
  )
);

-- 3. What goes with a membership ---------------------------------------------

create or replace function public.remove_member_data_on_leave()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
begin
  delete from public.drinks d
  where d.lobby_id = old.lobby_id
    and d.user_id = old.user_id;

  delete from public.member_state ms
  where ms.lobby_id = old.lobby_id
    and ms.user_id = old.user_id;

  delete from public.lobby_member_bac_params bp
  where bp.lobby_id = old.lobby_id
    and bp.user_id = old.user_id;

  -- Votes on motions that are still open: a member who has left is no longer
  -- counted among the members, so their vote must not be counted either.
  -- Votes on motions that are already decided stay as they are.
  delete from public.motion_votes mv
  using public.motions m
  where m.id = mv.motion_id
    and mv.lobby_id = old.lobby_id
    and mv.user_id = old.user_id
    and m.status = 'active';

  return old;
end;
$function$;

-- A trigger function is never called directly; nobody needs the right to.
revoke all on function public.remove_member_data_on_leave() from public;
revoke all on function public.remove_member_data_on_leave() from anon, authenticated;

drop trigger if exists trg_remove_member_data_on_leave on public.lobby_members;

create trigger trg_remove_member_data_on_leave
after delete on public.lobby_members
for each row
execute function public.remove_member_data_on_leave();
