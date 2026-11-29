import Foundation

/// What is typed into a drink form: the "Add Drink" section and the "Edit Drink"
/// sheet. Holds the three texts and answers whether they make a drink that can
/// be saved. No UI, no network.
struct DrinkDraft: Equatable {
  var name: String = ""
  var volumeText: String = ""
  var abvText: String = ""
  /// How long ago the drink was drunk, one of `DrinkTime.minutesAgoChoices`.
  /// 0 is "now". Only the "Add Drink" form offers it.
  var minutesAgo: Int = 0

  init(name: String = "", volumeText: String = "", abvText: String = "", minutesAgo: Int = 0) {
    self.name = name
    self.volumeText = volumeText
    self.abvText = abvText
    self.minutesAgo = minutesAgo
  }

  /// The form filled in with a drink that is about to be edited.
  init(editing drink: LobbyDrink) {
    self.init(
      name: drink.name,
      volumeText: String(format: "%.0f", drink.volumeMl),
      abvText: String(format: "%.1f", drink.abv)
    )
  }

  var trimmedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// The typed volume in whole millilitres, as it will be saved, or nil when
  /// it is not a number above zero.
  var volumeMl: Double? {
    guard let parsed = DecimalInput.parse(volumeText), parsed > 0 else { return nil }
    return DrinkAmounts.storedVolumeMl(parsed)
  }

  /// The typed ABV as it will be saved (two decimals, 100 becomes 99.99), or
  /// nil when it is not a number. Zero is allowed (water).
  var abv: Double? {
    guard let parsed = DecimalInput.parse(abvText), parsed >= 0 else { return nil }
    return DrinkAmounts.storedAbv(parsed)
  }

  /// True when there is a name, a volume and an ABV.
  var isComplete: Bool {
    !trimmedName.isEmpty && volumeMl != nil && abv != nil
  }

  /// Why the typed name is too long or the volume or ABV too large, or nil
  /// when all are fine.
  var limitMessage: String? {
    let problems = [
      NameLimits.message(for: name, kind: .drinkName),
      DrinkInputLimits.message(volumeMl: volumeMl, abv: abv)
    ].compactMap { $0 }
    return problems.isEmpty ? nil : problems.joined(separator: " ")
  }

  /// True when the button that saves the drink should be enabled.
  var canSubmit: Bool {
    isComplete && limitMessage == nil
  }
}
