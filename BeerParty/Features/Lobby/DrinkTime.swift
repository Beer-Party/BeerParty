import Foundation

/// When a drink was drunk, for the "When" choice of the "Add Drink" form.
/// Someone who logs the two beers of the last hour when they remember to
/// should not get both at the same minute: the BAC would start too high and
/// the graph would show a jump that did not happen. No UI, no network.
enum DrinkTime {
  /// The choices of the form, in minutes before now. 0 is "Now".
  static let minutesAgoChoices: [Int] = [0, 15, 30, 45, 60]

  /// The furthest back a drink can be placed.
  static let maxMinutesAgo = 60

  static func label(minutesAgo: Int) -> String {
    switch minutesAgo {
    case ...0:
      return "Now"
    case 60:
      return "1 hour ago"
    default:
      return "\(minutesAgo) min ago"
    }
  }

  /// The time for the form's choice, or nil for "Now": then the drink gets
  /// the moment it is saved, as it always did.
  static func consumedAt(minutesAgo: Int, now: Date) -> Date? {
    guard minutesAgo > 0 else { return nil }
    return now.addingTimeInterval(-Double(min(minutesAgo, maxMinutesAgo)) * 60)
  }

  /// The time a drink is saved with. `requested` is what the form asked for
  /// (nil for "now"). The result is never in the future, never more than an
  /// hour back and never before the lobby was made.
  ///
  /// - Parameter lobbyCreatedAt: when the lobby was made, if known. It comes
  ///   from the server's clock; should that be ahead of this phone's, "now"
  ///   wins, so the result is still not in the future.
  static func resolved(requested: Date?, now: Date, lobbyCreatedAt: Date?) -> Date {
    guard let requested else { return now }
    var result = min(requested, now)
    result = max(result, now.addingTimeInterval(-Double(maxMinutesAgo) * 60))
    if let lobbyCreatedAt {
      result = max(result, lobbyCreatedAt)
    }
    return min(result, now)
  }

  /// A drink can be edited or deleted for 15 minutes counted from the time
  /// it was drunk (`DrinkHistory.editWindow`), so one that is placed that far
  /// back, or further, cannot be corrected once it is added.
  static func canBeCorrectedAfterAdding(minutesAgo: Int) -> Bool {
    Double(minutesAgo) * 60 < DrinkHistory.editWindow
  }

  static let cannotBeCorrectedNote =
    "A drink from 15 minutes ago or earlier cannot be edited or deleted afterwards. Check it before adding."
}
