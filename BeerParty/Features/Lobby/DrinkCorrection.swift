import Foundation

/// Correcting a drink from the "Drink History" section of the lobby screen:
/// the "Edit Drink" sheet with what is typed into it, and which drink is
/// being saved or deleted right now. No UI, no network: the lobby screen
/// sends the requests and reports back.
struct DrinkCorrection: Equatable {
  /// What a tap on "Save" in the sheet led to.
  enum SaveStep: Equatable {
    /// The drink can no longer be changed: the sheet is closed, show `message`.
    case refused(message: String)
    /// The form does not make a drink; nothing happens.
    case incomplete
    /// Send these values, then call `saved` or `saveFailed`, and
    /// `finishSaving` at the very end.
    case send(Changes)
  }

  /// The values of an edited drink, as they will be saved.
  struct Changes: Equatable {
    let drinkID: UUID
    let name: String
    let volumeMl: Double
    let abv: Double
  }

  static let editRefusal = "Drinks can only be edited within 15 minutes of being added."
  static let deleteRefusal = "Drinks can only be deleted within 15 minutes of being added."

  /// The drink shown in the "Edit Drink" sheet, or nil when the sheet is closed.
  private(set) var editing: LobbyDrink?
  /// What is typed into the sheet.
  var draft = DrinkDraft()
  /// True while an edit is being saved.
  private(set) var isSaving = false
  /// The drink that is being deleted right now, if any.
  private(set) var deletingID: UUID?

  /// True while an edit or a delete is on its way. The lobby screen does not
  /// replace its drink list by a reloaded one in that time.
  var isBusy: Bool {
    isSaving || deletingID != nil
  }

  /// "Edit" on a drink: opens the sheet, filled in with that drink.
  mutating func begin(_ drink: LobbyDrink) {
    draft = DrinkDraft(editing: drink)
    editing = drink
  }

  /// "Cancel", a swipe down, or the lobby being gone: closes the sheet. A
  /// save that is on its way is not stopped by this.
  mutating func close() {
    editing = nil
  }

  /// A tap on "Save" for `drink`. `canModify` is the answer of
  /// `DrinkHistory.canModify` for it at this moment.
  mutating func save(_ drink: LobbyDrink, canModify: Bool) -> SaveStep {
    guard canModify else {
      editing = nil
      return .refused(message: Self.editRefusal)
    }
    guard let volumeMl = draft.volumeMl, let abv = draft.abv else {
      return .incomplete
    }
    isSaving = true
    return .send(Changes(drinkID: drink.id, name: draft.trimmedName, volumeMl: volumeMl, abv: abv))
  }

  /// The edit was saved: closes the sheet. "Saving..." stays until
  /// `finishSaving`.
  mutating func saved() {
    editing = nil
  }

  /// The save is over, whether it worked or not. After a failure the sheet
  /// stays open with what was typed.
  mutating func finishSaving() {
    isSaving = false
  }

  /// "Delete" on a drink. Returns false, and changes nothing, when the drink
  /// can no longer be changed (say `deleteRefusal` then); otherwise send
  /// the request and call `finishDeleting` at the end.
  mutating func beginDeleting(_ drink: LobbyDrink, canModify: Bool) -> Bool {
    guard canModify else { return false }
    deletingID = drink.id
    return true
  }

  /// The delete is over, whether it worked or not.
  mutating func finishDeleting() {
    deletingID = nil
  }
}
