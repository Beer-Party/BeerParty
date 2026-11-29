import Foundation

/// A drink's volume and ABV in the form the `drinks` table can hold:
/// `volume_ml` is a whole number (an `integer` column) and `abv` has two
/// decimals and stays below 100 (`numeric(4,2)`, at most 99.99). A value the
/// table cannot hold is not rounded by the database: it refuses the whole
/// drink. No UI, no network.
enum DrinkAmounts {
  /// The largest ABV the column can hold.
  static let maxStoredAbv: Double = 99.99

  /// The volume in whole millilitres. A volume above zero never rounds down
  /// to zero (0.4 ml becomes 1 ml), so a drink stays a drink.
  static func storedVolumeMl(_ volumeMl: Double) -> Double {
    guard volumeMl > 0 else { return volumeMl }
    return max(1, volumeMl.rounded())
  }

  /// The same as an integer, the way it is written into a request, so that
  /// it can never be sent as "34.0". nil only for a value that is not a
  /// number an integer can hold; no drink within the limits is.
  static func wholeMillilitres(_ volumeMl: Double) -> Int? {
    Int(exactly: storedVolumeMl(volumeMl))
  }

  /// The ABV with two decimals, and 99.99 for anything from there up to the
  /// app's own limit of 100 (`DrinkInputLimits.maxAbv`). A value above that
  /// limit is returned as it is: it is refused with a message elsewhere and
  /// must not be turned into something that passes.
  static func storedAbv(_ abv: Double) -> Double {
    let rounded = (abv * 100).rounded() / 100
    guard rounded <= DrinkInputLimits.maxAbv else { return rounded }
    return min(rounded, maxStoredAbv)
  }
}
