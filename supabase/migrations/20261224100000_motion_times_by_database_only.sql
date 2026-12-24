-- The times of a motion are set by the database, not by the proposer's phone
-- (backlog B45, step 1).
--
-- The app sends target_at and voting_closes_at with a new motion, worked out
-- from the phone's own clock; only created_at was the database's. The trigger
-- function set_motion_timestamps filled the two in only when they were
-- missing, and the rule for new rows (motions_insert_member) does not look at
-- them. Everything afterwards takes them as true: votes are refused after
-- voting_closes_at, the motion is decided then, and "Motion time: Head
-- towards ..." is said at target_at.
--
--   * A phone whose clock is ten minutes fast keeps voting open for twenty
--     minutes and sends the lobby off ten minutes late.
--   * A phone whose clock is ten minutes slow cannot propose at all: the
--     checks motions_vote_close_after_create and motions_target_after_create
--     refuse the row, and the phone says "Couldn't create the motion".
--   * A modified app can send any times it likes, for example a voting time
--     that ends next year. With one open motion per lobby
--     (20261216100000_one_open_motion_per_lobby.sql) that motion then stands
--     in the way of every other one until all members have voted.
--
-- This file replaces the function, and nothing else. From then on the three
-- times of a new motion are always:
--
--   created_at       = now()
--   target_at        = created_at + delay_minutes
--   voting_closes_at = the earlier of created_at + 10 minutes and target_at
--
-- whatever the client sent. The third line is the app's own rule
-- (MotionTally.votingClosesAt, backlog B17); the old function gave ten
-- minutes even to a motion that is due in five.
--
-- For the current app on a phone with the right time nothing changes: it
-- sends the same values, to within the second the request takes, and reads
-- the stored row back. A later app version stops sending the two times (B45
-- step 2); do not ship that version before this file is run, or every
-- motion gets ten minutes of voting again.
--
-- delay_minutes is still the client's, and still held to 5, 10, ... 45 by
-- motions_delay_minutes_check. Without it the row is refused as before
-- (target_at would be empty).
--
-- The trigger runs before a row is inserted only; closing a motion, which is
-- an update, is not touched. It can be run before or after the other files
-- that are waiting.
--
-- Not applied automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

begin;

create or replace function public.set_motion_timestamps()
returns trigger
language plpgsql
as $function$
begin
  new.created_at := now();
  new.target_at := new.created_at + make_interval(mins => new.delay_minutes);
  new.voting_closes_at := least(new.created_at + interval '10 minutes', new.target_at);
  return new;
end;
$function$;

-- The trigger is in the database already (supabase/schema.sql, section 5).
-- It is made again here so that this file does what it says on its own.
drop trigger if exists trg_set_motion_timestamps on public.motions;
create trigger trg_set_motion_timestamps
before insert on public.motions
for each row execute function public.set_motion_timestamps();

commit;
