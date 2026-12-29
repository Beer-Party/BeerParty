-- The age of a shared position is set by the database, not by the phone that
-- sent it (backlog B46).
--
-- member_state.updated_at is the age of a member's position. The app sends
-- its own clock's time with every position, the database stored what it was
-- given, and two things read the column as true:
--
--   * every other phone hides a pin whose updated_at is more than five
--     minutes old. A member whose clock is six minutes slow shares all night
--     and is on nobody's map, with no word about it; one whose clock is fast
--     stays on the map for that much longer after sharing has stopped;
--   * clear_stale_member_locations (20261113110000, backlog S5) empties
--     positions that are older than an hour. A row dated ahead, by a wrong
--     clock or a modified app, is kept for as long as its date says.
--
-- This file adds one trigger on public.member_state, before insert and
-- before update. It sets updated_at to now():
--
--   * on every new row;
--   * on an update that changes lat or lng, also to empty;
--   * on an update that sends a time other than the stored one. That is how
--     a position that has not changed is told from a write of the BAC: a
--     member who stands still sends the same lat and lng again every two
--     minutes with a new time (LocationResend), and must stay on the map;
--     the BAC write (UpsertMemberBACRequest) sends no time at all, so the
--     stored one comes through unchanged and is kept, as S14 wants.
--
-- So a client can renew the age of its position only to "now", and only by
-- writing; it can no longer date it back or ahead.
--
-- No app change is needed. The phone goes on sending its time; the value is
-- no longer stored, it only says "this write is about the position". The
-- viewer's own clock still decides the five minutes on the map, but then one
-- clock is wrong and not two, and the owner of that clock sees every pin go,
-- not just one.
--
-- Two things that follow, neither seen by a user:
--
--   * clear_stale_member_locations empties lat and lng, which is a change, so
--     the rows it empties get updated_at = now() (its header says the column
--     is left alone). An empty position has no age that anything reads.
--   * joining a lobby a second time sends a time without a position
--     (UpsertMemberStateRequest) and renews the age of a position that is
--     still stored, as it did before with the phone's time.
--
-- The function runs with the rights of whoever writes the row and reads no
-- table. It can be run before or after the other files that are waiting.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

begin;

create or replace function public.set_member_state_position_time()
returns trigger
language plpgsql
as $function$
begin
  if tg_op = 'INSERT' then
    new.updated_at := now();
  elsif new.lat is distinct from old.lat
     or new.lng is distinct from old.lng
     or new.updated_at is distinct from old.updated_at then
    new.updated_at := now();
  end if;
  return new;
end;
$function$;

-- A trigger function cannot be called on its own; this only keeps the list
-- of what the client roles may run as short as it was.
revoke all on function public.set_member_state_position_time() from public, anon, authenticated;

drop trigger if exists trg_set_member_state_position_time on public.member_state;
create trigger trg_set_member_state_position_time
before insert or update on public.member_state
for each row execute function public.set_member_state_position_time();

commit;
