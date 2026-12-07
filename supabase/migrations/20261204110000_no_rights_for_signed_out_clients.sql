-- Signed-out clients get no rights on the tables and functions (backlog S12).
--
-- The app's public key is inside the app, so anyone can read it and talk to
-- the database as the role "anon" (a client that is not signed in). As found
-- on 2026-11-30 and again on 2026-12-04, anon held INSERT, SELECT, UPDATE and
-- DELETE on every table in public and could call every function there. Only
-- the row rules stood in the way, and several of them are written "to
-- public" and rely on auth.uid() being empty. One loose rule (as
-- lm_insert_self was, S11) would then be open to people without an account.
--
-- The app never talks to these tables signed out: login only uses the auth
-- service, and the Lock Screen buttons send the user's own token. So nothing
-- changes for users.
--
-- After this file:
--
--   1. anon has no rights on any table, view or sequence in public.
--   2. No function in public can be called by anon, or by "everyone" (the
--      built-in grant to PUBLIC that every new function starts with).
--      Signed-in users keep what they were given by name: every function
--      that exists today carries its own grant to "authenticated", and the
--      two the app and the row rules need are granted again below to be
--      sure. Trigger functions are not affected: a trigger runs whoever
--      caused it.
--   3. close_expired_motions only closes motions in lobbies the caller is a
--      member of. Until now any caller could close the due motions of any
--      lobby, or of all lobbies at once with no argument. A caller without
--      a user (the SQL editor, a scheduled job) still closes everything.
--      The counting is unchanged from the file of 2026-11-12 (S3).
--
-- Not changed here: is_lobby_member(lobby, user) still tells a signed-in
-- caller whether any user is in any lobby; the row rules call it as the
-- signed-in user, so it has to stay callable. And new tables or functions
-- made later in public get the Supabase default rights for anon again: a
-- migration that adds one should take them away in the same file.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once, and in any order with the
-- other files that are waiting.

-- 1. Tables, views and sequences.
revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;

-- 2. Functions: every one that exists in public now, whatever it is called,
--    so that the two that the waiting file of 2026-11-27 adds are covered
--    whether or not it has been run.
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as signature
    from pg_catalog.pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.prokind in ('f', 'p')
  loop
    execute format('revoke all on function %s from public, anon', f.signature);
  end loop;
end;
$$;

grant execute on function public.is_lobby_member(uuid, uuid) to authenticated;

-- 3. close_expired_motions: members only.
create or replace function public.close_expired_motions(p_lobby_id uuid default null)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  updated_count int;
  caller uuid := auth.uid();
begin
  -- Belt and braces: should anon ever be given the right to call this
  -- again, it still closes nothing.
  if caller is null and coalesce(auth.role(), '') = 'anon' then
    return 0;
  end if;

  with candidates as (
    select m.id,
           (select count(*)
              from public.motion_votes mv
             where mv.motion_id = m.id
               and mv.vote = 'aye') as aye_count,
           greatest((select count(*)
                       from public.lobby_members lm
                      where lm.lobby_id = m.lobby_id), 1) as member_count
    from public.motions m
    where m.status = 'active'
      and m.voting_closes_at <= now()
      and (p_lobby_id is null or m.lobby_id = p_lobby_id)
      -- A signed-in caller: only lobbies they are a member of. No user at
      -- all (SQL editor, scheduled job): everything, as before.
      and (
        caller is null
        or exists (
          select 1
          from public.lobby_members me
          where me.lobby_id = m.lobby_id
            and me.user_id = caller
        )
      )
  )
  update public.motions m
  set status = 'closed',
      passed = ((c.aye_count::numeric / c.member_count::numeric) > (2.0 / 3.0)),
      resolved_at = coalesce(m.resolved_at, now())
  from candidates c
  where m.id = c.id;

  get diagnostics updated_count = row_count;
  return updated_count;
end;
$$;

revoke all on function public.close_expired_motions(uuid) from public, anon;
grant execute on function public.close_expired_motions(uuid) to authenticated;
