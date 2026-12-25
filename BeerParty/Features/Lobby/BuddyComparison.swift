import Foundation

/// How the current user's BAC compares with one other member's, for the
/// "buddy" section of the lobby screen.
struct BuddyComparisonData: Equatable {
  let buddyNickname: String
  let bacGap: Double
  let standardBeerGap: Double
  let isAhead: Bool

  var isEven: Bool {
    bacGap < 0.01
  }

  /// The line above the numbers: who is ahead, or that the two are level.
  var headline: String {
    if isEven {
      return "You and \(buddyNickname) are neck-and-neck."
    }
    return "You are \(isAhead ? "ahead of" : "behind") \(buddyNickname)."
  }

  /// Where the current user stands, for the sign and the colour next to the
  /// headline. Level wins over ahead and behind, as in the headline.
  var standing: BuddyStanding {
    if isEven {
      return .level
    }
    return isAhead ? .ahead : .behind
  }

  /// The words under the second number: "standard beers ahead" or "behind".
  var standardBeerCaption: String {
    "standard beers \(isAhead ? "ahead" : "behind")"
  }

  /// The whole comparison as one sentence group, for VoiceOver, with the
  /// difference said in `unit`.
  func spokenSummary(in unit: BACUnit) -> String {
    let gap = unit.spokenText(fromPerMille: bacGap)
    let beers = String(format: "%.2f", standardBeerGap)
    return "\(headline) BAC difference \(gap). About \(beers) \(standardBeerCaption)."
  }
}

/// Whether the current user's BAC is above, below or level with the buddy's.
enum BuddyStanding: Equatable {
  case ahead
  case behind
  case level
}

enum BuddyComparison {
  /// Grams of alcohol in a standard beer: 330 ml at 5 %, ethanol at 0.789 g/ml.
  static let standardBeerGrams = 330.0 * 0.05 * 0.789

  /// Compares the current user with the chosen buddy. Returns nil when no buddy
  /// is chosen or either of the two is missing from the snapshot.
  ///
  /// The gap in standard beers is how many beers would move the current user's
  /// own BAC by the gap, so it uses the current user's body-water value.
  static func compare(
    current: [MemberBACSnapshot],
    currentUserID: UUID,
    buddyID: UUID?,
    currentUserParams: LobbyBACParamsData?
  ) -> BuddyComparisonData? {
    guard let buddyID,
          let me = current.first(where: { $0.userId == currentUserID }),
          let buddy = current.first(where: { $0.userId == buddyID }) else {
      return nil
    }

    let bacGapSigned = me.bac - buddy.bac
    let bacGap = abs(bacGapSigned)
    let parameters = BACCalculator.parameters(for: currentUserParams)
    let alcoholGramsGap = bacGap * parameters.tbw / 0.84
    let standardBeerGap = alcoholGramsGap / standardBeerGrams

    return BuddyComparisonData(
      buddyNickname: buddy.nickname,
      bacGap: bacGap,
      standardBeerGap: standardBeerGap,
      isAhead: bacGapSigned >= 0
    )
  }
}
