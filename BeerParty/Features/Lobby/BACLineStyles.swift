import CoreGraphics
import Foundation

/// How one member's line on the graph is drawn: which colour of the palette
/// and which stroke.
struct BACLineStyle: Equatable {
  /// The stroke of a line. The palette has a fixed number of colours; when a
  /// lobby has more members than that, the colours start again and the
  /// stroke tells the rounds apart.
  enum Stroke: Equatable {
    case solid
    case dashed
    case dotted

    /// The lengths of drawn and empty stretches for `StrokeStyle.dash`,
    /// meant for a line three points wide with round ends. Empty for a
    /// line without gaps.
    var dash: [CGFloat] {
      switch self {
      case .solid:
        return []
      case .dashed:
        return [9, 7]
      case .dotted:
        return [0.5, 7]
      }
    }
  }

  /// The position of the colour in the palette.
  let colorIndex: Int
  let stroke: Stroke
}

/// One line of the graph: whose it is, the name in the legend, and how it is
/// drawn.
struct BACLine: Equatable {
  let userId: UUID
  let label: String
  let style: BACLineStyle
}

/// Gives every member's line a colour and a stroke. With more members than
/// colours, two lines get the same colour; the second round of colours is
/// drawn dashed and the third dotted, so that no two of the first
/// `3 x colours` lines look alike. No UI, no network.
enum BACLineStyles {
  private static let strokes: [BACLineStyle.Stroke] = [.solid, .dashed, .dotted]

  /// Colour and stroke for the line at `position` (counted from zero) with
  /// a palette of `colorCount` colours. After three rounds the strokes start
  /// again as well.
  static func style(forLineAt position: Int, colorCount: Int) -> BACLineStyle {
    guard colorCount > 0, position >= 0 else {
      return BACLineStyle(colorIndex: 0, stroke: .solid)
    }
    let round = position / colorCount
    return BACLineStyle(
      colorIndex: position % colorCount,
      stroke: strokes[round % strokes.count]
    )
  }

  /// The lines of the graph, one per member who has a point, ordered by
  /// user id: every phone in the lobby then draws the same member in the
  /// same colour and stroke.
  static func lines(for points: [BACPoint], colorCount: Int) -> [BACLine] {
    var labelByUserID: [UUID: String] = [:]
    for point in points where labelByUserID[point.userId] == nil {
      labelByUserID[point.userId] = point.label
    }

    let orderedIDs = labelByUserID.keys.sorted { $0.uuidString < $1.uuidString }
    return orderedIDs.enumerated().map { position, userID in
      BACLine(
        userId: userID,
        label: labelByUserID[userID] ?? "",
        style: style(forLineAt: position, colorCount: colorCount)
      )
    }
  }

  /// The stroke of each member's line, for looking it up while drawing.
  static func strokeByUserID(_ lines: [BACLine]) -> [UUID: BACLineStyle.Stroke] {
    var strokes: [UUID: BACLineStyle.Stroke] = [:]
    for line in lines {
      strokes[line.userId] = line.style.stroke
    }
    return strokes
  }
}
