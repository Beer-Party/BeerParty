import Foundation

/// The unit a BAC is written in. The app works in per mille everywhere:
/// what is calculated, stored and uploaded stays in per mille. Only what
/// is shown or spoken goes through here. No UI, no network.
enum BACUnit: Equatable {
  /// Grams per litre, "0.80‰": most of continental Europe.
  case perMille
  /// A tenth of that, "0.080%": the United States, Canada, the United
  /// Kingdom, Australia and New Zealand, where the limit people know is
  /// "0.08" or "0.05".
  case percent

  /// The regions in which a BAC is written as a percentage.
  static let percentRegions: Set<String> = ["US", "CA", "GB", "AU", "NZ"]

  /// The unit for a region code such as "DE" or "US". Per mille when the
  /// region is not known.
  static func forRegion(_ regionCode: String?) -> BACUnit {
    guard let regionCode else { return .perMille }
    return percentRegions.contains(regionCode.uppercased()) ? .percent : .perMille
  }

  /// The unit for the region the phone is set to.
  static var current: BACUnit {
    forRegion(Locale.current.region?.identifier)
  }

  /// A value in per mille as a number in this unit.
  func value(fromPerMille bac: Double) -> Double {
    switch self {
    case .perMille:
      return bac
    case .percent:
      return bac / 10
    }
  }

  /// How a value is written in the lists: "0.80‰" or "0.080%".
  func text(fromPerMille bac: Double) -> String {
    switch self {
    case .perMille:
      return String(format: "%.2f‰", value(fromPerMille: bac))
    case .percent:
      return String(format: "%.3f%%", value(fromPerMille: bac))
    }
  }

  /// One more decimal, for the point under the finger on the graph:
  /// "0.803‰" or "0.0803%".
  func preciseText(fromPerMille bac: Double) -> String {
    switch self {
    case .perMille:
      return String(format: "%.3f‰", value(fromPerMille: bac))
    case .percent:
      return String(format: "%.4f%%", value(fromPerMille: bac))
    }
  }

  /// How a value is said by VoiceOver: "0.80 per mille" or "0.080 percent".
  func spokenText(fromPerMille bac: Double) -> String {
    switch self {
    case .perMille:
      return String(format: "%.2f per mille", value(fromPerMille: bac))
    case .percent:
      return String(format: "%.3f percent", value(fromPerMille: bac))
    }
  }
}
