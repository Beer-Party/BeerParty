-- Invite codes can no longer be tried without limit (backlog S20, step 2).
--
-- join_lobby(p_invite_code, p_nickname), written for S11 in
-- 20261127120000_join_and_create_lobby_functions.sql, answers every call,
-- however many wrong codes the caller has tried before. Once S11 step 2 has
-- closed the other ways in, the invite code is the only thing between a
-- stranger with an account and what members read (live positions, drinks,
-- the body values behind the BAC), and a modified client could then try
-- codes as fast as the database answers.
--
-- This file adds a small table, public.join_attempts, and replaces
-- join_lobby with a version that
--
--   1. notes every call with a code that no open lobby has: who, and when.
--      The typed code is NOT stored.
--   2. refuses every call, also one with a right code, while the caller has
--      ten or more such notes from the last hour (error P0004). Ten wrong
--      codes within an hour are looked at, the next call is refused; an
--      hour after the first of the ten the caller may try again.
--   3. takes one caller's calls one after the other (an advisory lock per
--      user for the length of the call), so that a burst of calls sent at
--      once cannot slip past the count.
--
-- ONE THING CHANGES IN HOW THE FUNCTION ANSWERS. Until now a wrong code
-- raised the error P0002. An error undoes everything the call did, the note
-- included, so a wrong code is now answered with NO ROW and no error: an
-- empty answer means "no open lobby has that invite code". The app does not
-- call join_lobby yet (S11 step 1b); when it does, it must read an empty
-- answer that way. All other errors are as before:
--   28000  not signed in
--   22023  nickname or invite code not acceptable
--   P0003  several open lobbies have that code (they differ only in case)
--   P0004  too many wrong codes; try again later (new)
--
-- A right code does not clear the notes. Otherwise someone could join a
-- lobby of their own between guesses and start from zero each time. Ten
-- typing slips in an hour is more than a guest at the door needs.
--
-- Notes older than a day are deleted the next time the same user types a
-- wrong code, and all of a user's notes go with the account. Nobody can
-- read or write the table from the app: row level security is on and there
-- is no rule, and the roles anon and authenticated hold no right on it.
-- Only join_lobby, which runs with the rights of its owner, uses it.
--
-- What this does not stop: someone who makes many accounts has ten tries an
-- hour with each. With six characters from 31 (InviteCodeSuggestion) there
-- are about 890 million codes, so that takes a very large number of
-- accounts; Supabase's own limits on sign-ups are the brake there.
--
-- Nothing changes for users when this file is applied: the app does not
-- call join_lobby yet.
--
-- Order: run 20261127120000_join_and_create_lobby_functions.sql first (this
-- file replaces its join_lobby and leaves create_lobby alone). If that file
-- is ever run again after this one, run this one again too, because it puts
-- the older join_lobby back.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

create table if not exists public.join_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  attempted_at timestamptz not null default now()
);

create index if not exists join_attempts_user_time
  on public.join_attempts using btree (user_id, attempted_at);

-- No rule on purpose: with row level security on and no rule, no client can
-- read or write a row. The rights are taken away as well (Supabase gives new
-- tables to anon and authenticated).
alter table public.join_attempts enable row level security;
revoke all on table public.join_attempts from public, anon, authenticated;

create or replace function public.join_lobby(p_invite_code text, p_nickname text)
returns table (lobby_id uuid, lobby_name text)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  -- Ten wrong codes within an hour, then a pause until the oldest of them
  -- is an hour old.
  c_max_failed constant integer := 10;
  c_window constant interval := interval '1 hour';
  v_user_id uuid := auth.uid();
  v_code text := btrim(coalesce(p_invite_code, ''));
  v_nickname text := btrim(coalesce(p_nickname, ''));
  v_failed integer;
  v_matches integer;
  v_lobby_id uuid;
  v_lobby_name text;
begin
  if v_user_id is null then
    raise exception 'Not signed in.' using errcode = '28000';
  end if;
  if v_nickname = '' or length(v_nickname) >= 30 then
    raise exception 'A nickname needs 1 to 29 characters.' using errcode = '22023';
  end if;
  if v_code = '' then
    raise exception 'An invite code is needed.' using errcode = '22023';
  end if;

  -- One call of this user at a time, until the call is over: the count
  -- below then holds for a burst of calls too.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('join_lobby:' || v_user_id::text, 0)
  );

  select count(*) into v_failed
  from public.join_attempts a
  where a.user_id = v_user_id
    and a.attempted_at > now() - c_window;

  if v_failed >= c_max_failed then
    raise exception 'Too many wrong invite codes. Try again later.' using errcode = 'P0004';
  end if;

  -- A code spelled exactly as typed wins over ones that differ in case.
  select count(*) into v_matches
  from public.lobbies l
  where l.invite_code = v_code and l.is_active;

  if v_matches = 1 then
    select l.id, l.name into v_lobby_id, v_lobby_name
    from public.lobbies l
    where l.invite_code = v_code and l.is_active;
  else
    select count(*) into v_matches
    from public.lobbies l
    where lower(l.invite_code) = lower(v_code) and l.is_active;

    if v_matches = 0 then
      -- A wrong code: note it and answer with no row. Not an error, which
      -- would undo the note.
      delete from public.join_attempts a
      where a.user_id = v_user_id
        and a.attempted_at < now() - interval '1 day';
      insert into public.join_attempts (user_id) values (v_user_id);
      return;
    elsif v_matches > 1 then
      raise exception 'Several lobbies share that invite code.' using errcode = 'P0003';
    end if;

    select l.id, l.name into v_lobby_id, v_lobby_name
    from public.lobbies l
    where lower(l.invite_code) = lower(v_code) and l.is_active;
  end if;

  -- Joining again keeps the role (the host stays 'admin') and takes the new
  -- nickname.
  insert into public.lobby_members as m (lobby_id, user_id, nickname, role)
  values (v_lobby_id, v_user_id, v_nickname, 'guest')
  on conflict on constraint lobby_members_pkey
  do update set nickname = excluded.nickname;

  insert into public.member_state (lobby_id, user_id)
  values (v_lobby_id, v_user_id)
  on conflict on constraint member_state_pkey do nothing;

  return query select v_lobby_id, v_lobby_name;
end;
$$;

-- Signed-in users only, as before. (`create or replace` keeps the rights of
-- an existing function; these lines are for a database that never had it.)
revoke all on function public.join_lobby(text, text) from public, anon;
grant execute on function public.join_lobby(text, text) to authenticated;
