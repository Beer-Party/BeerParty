-- A new drink needs an open lobby and a believable time (backlog S17).
--
-- The only rule for new rows in public.drinks, "user inserts own drinks",
-- asks for two things: the user is a member of the lobby, and the row carries
-- the user's own id (supabase/schema.sql, section 6). That the lobby is open
-- and that the drink's time makes sense is checked by the app alone
-- (insertDrink, the Lock Screen buttons, DrinkTime.resolved). An older or
-- modified app can therefore add a drink to last month's lobby, or one dated
-- next week; it is then in every member's graph and in "Live BAC".
--
-- This file replaces that rule by one that asks for the same two things and,
-- for a real drink (volume_ml above 0), also for:
--
--   1. an open lobby (lobbies.is_active), as motions_insert_member does for
--      motions;
--   2. consumed_at not before the lobby was made and not in the future, with
--      ten minutes of room on both sides, because consumed_at is the phone's
--      clock and the two limits are the server's.
--
-- Rows with 0 ml (or no volume) pass as before. That is how "made it home",
-- "lobby closed" and "motion due" are still written (backlog B5), two of
-- them after the lobby has closed. They add nothing to anybody's BAC. When
-- B5 step 4 removes those rows, the "volume_ml above 0" exception can go.
--
-- The app needs no change: it answers a closed lobby before it sends, it
-- never sends a time outside these limits unless the phone's clock is more
-- than ten minutes wrong, and a refused insert is shown as "Couldn't add the
-- drink."
--
-- Rows that are already in the table are not touched. Not applied
-- automatically. An owner runs this in the Supabase SQL editor (or
-- `supabase db push`). Safe to run more than once.

drop policy if exists "user inserts own drinks" on public.drinks;
drop policy if exists drinks_insert_own_open_lobby on public.drinks;

create policy drinks_insert_own_open_lobby
on public.drinks
as permissive
for insert
to authenticated
with check (
  user_id = auth.uid()
  and public.is_lobby_member(lobby_id, auth.uid())
  and (
    coalesce(volume_ml, 0) <= 0
    or exists (
      select 1
      from public.lobbies l
      where l.id = drinks.lobby_id
        and l.is_active = true
        and drinks.consumed_at >= l.created_at - interval '10 minutes'
        and drinks.consumed_at <= now() + interval '10 minutes'
    )
  )
);
