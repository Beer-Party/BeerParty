import Foundation

/// How much of the evening the intoxication graph shows: the last two
/// hours, the last five, or everything since the first drink. No UI, no
/// network.
enum BACTimeframe: String, CaseIterable, Identifiable {
  case past2Hours = "2h"
  case past5Hours = "5h"
  case all = "All"

  var id: Self { self }

  /// The short word on the control.
  var label: String { rawValue }

  /// What VoiceOver says instead of "2 h".
  var spokenLabel: String {
    switch self {
    case .past2Hours:
      return "Last 2 hours"
    case .past5Hours:
      return "Last 5 hours"
    case .all:
      return "Everything"
    }
  }

  /// The length of the window, or nil for everything.
  var duration: TimeInterval? {
    switch self {
    case .past2Hours:
      return 2 * 60 * 60
    case .past5Hours:
      return 5 * 60 * 60
    case .all:
      return nil
    }
  }
}
