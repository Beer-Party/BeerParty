import Foundation

/// The drinks of a lobby as the lobby screen holds them: the list that is
/// shown and counted, where the 30-second refresh goes on asking from, and
/// whether a drink of this member is on its way. The rows the server
/// sends also hold "Made it home", "lobby closed" and "motion due" as
/// prefixed rows (`LobbySystemEvent`); they move the cursor and never
/// enter the list. No UI, no network: the lobby screen sends the requests
/// and reports back.
struct LobbyDrinkList {
  /// The real drinks of every member, oldest first once anything was added.
  private(set) var shown: [LobbyDrink] = []
  /// The 30-second refresh asks for rows later than this. Nil until the
  /// lobby has been loaded: nothing is asked for before.
  private(set) var cursor: Date?
  /// True while a drink of this member is being sent: the add buttons are
  /// off, and the full reload waits.
  private(set) var isAdding = false

  /// The lobby was loaded. `rows` is everything in `drinks`, prefixed rows
  /// included. Without any row the refresh asks from `now` on.
  mutating func loaded(rows: [LobbyDrink], now: Date) {
    shown = rows.filter { !LobbySystemEvent.isSystemEvent($0) }
    cursor = rows.map(\.consumedAt).max() ?? now
  }

  /// A drink of this member starts on its way. Call `finishAdding` when
  /// the request is over, whether it worked or not.
  mutating func beginAdding() {
    isAdding = true
  }

  mutating func finishAdding() {
    isAdding = false
  }

  /// The server took this member's new drink. The cursor stays where it
  /// was (`DrinkListReload.cursorAfterOwnInsert`, B33).
  mutating func added(_ drink: LobbyDrink) {
    shown.append(drink)
    sort()
    cursor = DrinkListReload.cursorAfterOwnInsert(current: cursor, inserted: drink)
  }

  /// The server took the changes to a drink. One that is no longer in the
  /// list (deleted meanwhile) is not put back.
  mutating func updated(_ drink: LobbyDrink) {
    guard let index = shown.firstIndex(where: { $0.id == drink.id }) else { return }
    shown[index] = drink
    sort()
  }

  /// The server deleted a drink.
  mutating func removed(id: UUID) {
    shown.removeAll { $0.id == id }
  }

  /// The 30-second refresh answered with the rows later than the cursor,
  /// prefixed rows included. Drinks the full reload has delivered already
  /// are not added twice. No rows: nothing changes, the cursor neither.
  mutating func refreshed(with rows: [LobbyDrink]) {
    guard !rows.isEmpty else { return }
    let new = DrinkListReload.drinksNotShown(
      rows.filter { !LobbySystemEvent.isSystemEvent($0) },
      shown: shown
    )
    if !new.isEmpty {
      shown.append(contentsOf: new)
      sort()
    }
    cursor = rows.map(\.consumedAt).max()
  }

  /// The full reload answered with every row of the lobby. `shownBefore`
  /// is `shown` as it was when the request was sent: an answer that the
  /// list has moved on from is dropped (`DrinkListReload.reloadedList`).
  mutating func reloaded(shownBefore: [LobbyDrink], fetched rows: [LobbyDrink]) {
    guard let list = DrinkListReload.reloadedList(
      shownBefore: shownBefore,
      shownNow: shown,
      fetched: rows.filter { !LobbySystemEvent.isSystemEvent($0) }
    ) else { return }
    shown = list
  }

  private mutating func sort() {
    shown.sort { $0.consumedAt < $1.consumedAt }
  }
}
