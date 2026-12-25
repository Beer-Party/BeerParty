import XCTest
@testable import BeerParty

@MainActor
final class BACLineStylesTests: XCTestCase {

  private let time = Date(timeIntervalSince1970: 1_800_000_000)

  private func id(_ number: Int) -> UUID {
    UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", number))!
  }

  private func point(_ userID: UUID, _ label: String, minute: Int = 0) -> BACPoint {
    BACPoint(
      id: "\(userID.uuidString)-\(minute)",
      userId: userID,
      nickname: label,
      label: label,
      time: time.addingTimeInterval(Double(minute) * 60),
      bac: 0.5
    )
  }

  // MARK: - Colour and stroke for the nth line

  func testTheFirstRoundIsSolidInPaletteOrder() {
    for position in 0..<8 {
      XCTAssertEqual(
        BACLineStyles.style(forLineAt: position, colorCount: 8),
        BACLineStyle(colorIndex: position, stroke: .solid)
      )
    }
  }

  func testTheNinthLineHasTheFirstColourDashed() {
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: 8, colorCount: 8),
      BACLineStyle(colorIndex: 0, stroke: .dashed)
    )
  }

  func testTheThirdRoundIsDotted() {
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: 16, colorCount: 8),
      BACLineStyle(colorIndex: 0, stroke: .dotted)
    )
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: 23, colorCount: 8),
      BACLineStyle(colorIndex: 7, stroke: .dotted)
    )
  }

  func testNoTwoOfTheFirstTwentyFourLinesLookAlike() {
    let styles = (0..<24).map { BACLineStyles.style(forLineAt: $0, colorCount: 8) }

    for first in 0..<24 {
      for second in (first + 1)..<24 {
        XCTAssertNotEqual(styles[first], styles[second], "lines \(first) and \(second)")
      }
    }
  }

  func testAfterThreeRoundsTheStrokesStartAgain() {
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: 24, colorCount: 8),
      BACLineStyle(colorIndex: 0, stroke: .solid)
    )
  }

  func testAPaletteWithoutColoursDoesNotCrash() {
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: 5, colorCount: 0),
      BACLineStyle(colorIndex: 0, stroke: .solid)
    )
    XCTAssertEqual(
      BACLineStyles.style(forLineAt: -1, colorCount: 8),
      BACLineStyle(colorIndex: 0, stroke: .solid)
    )
  }

  func testTheColourIsAlwaysInThePalette() {
    for position in 0..<100 {
      let index = BACLineStyles.style(forLineAt: position, colorCount: 8).colorIndex
      XCTAssertTrue((0..<8).contains(index))
    }
  }

  // MARK: - Strokes

  func testOnlyASolidLineHasNoGaps() {
    XCTAssertTrue(BACLineStyle.Stroke.solid.dash.isEmpty)
    XCTAssertEqual(BACLineStyle.Stroke.dashed.dash.count, 2)
    XCTAssertEqual(BACLineStyle.Stroke.dotted.dash.count, 2)
    XCTAssertNotEqual(BACLineStyle.Stroke.dashed.dash, BACLineStyle.Stroke.dotted.dash)
  }

  // MARK: - The lines of a graph

  func testOneLinePerMemberOrderedByUserID() {
    let points = [
      point(id(3), "Cleo"),
      point(id(1), "Ada"),
      point(id(3), "Cleo", minute: 5),
      point(id(2), "Bob"),
      point(id(1), "Ada", minute: 5)
    ]

    let lines = BACLineStyles.lines(for: points, colorCount: 8)

    XCTAssertEqual(lines.map(\.userId), [id(1), id(2), id(3)])
    XCTAssertEqual(lines.map(\.label), ["Ada", "Bob", "Cleo"])
    XCTAssertEqual(lines.map(\.style.colorIndex), [0, 1, 2])
    XCTAssertEqual(lines.map(\.style.stroke), [.solid, .solid, .solid])
  }

  func testTheOrderOfThePointsDoesNotChangeAMembersStyle() {
    let points = (1...10).map { point(id($0), "Member \($0)") }

    let forwards = BACLineStyles.lines(for: points, colorCount: 8)
    let backwards = BACLineStyles.lines(for: points.reversed(), colorCount: 8)

    XCTAssertEqual(forwards, backwards)
  }

  func testInALobbyOfNineTheNinthLineIsDashed() {
    let points = (1...9).map { point(id($0), "Member \($0)") }

    let lines = BACLineStyles.lines(for: points, colorCount: 8)

    XCTAssertEqual(lines.count, 9)
    XCTAssertEqual(lines[0].style, BACLineStyle(colorIndex: 0, stroke: .solid))
    XCTAssertEqual(lines[8].userId, id(9))
    XCTAssertEqual(lines[8].style, BACLineStyle(colorIndex: 0, stroke: .dashed))
  }

  func testNoPointsNoLines() {
    XCTAssertTrue(BACLineStyles.lines(for: [], colorCount: 8).isEmpty)
  }

  func testStrokeByUserID() {
    let points = (1...9).map { point(id($0), "Member \($0)") }
    let strokes = BACLineStyles.strokeByUserID(BACLineStyles.lines(for: points, colorCount: 8))

    XCTAssertEqual(strokes.count, 9)
    XCTAssertEqual(strokes[id(1)], .solid)
    XCTAssertEqual(strokes[id(9)], .dashed)
    XCTAssertNil(strokes[id(10)])
  }

  func testThePaletteTheGraphUsesHasEightColours() {
    // The numbers in the backlog and the log ("from the ninth member on")
    // rest on this.
    XCTAssertEqual(AeroTheme.chartPalette.count, 8)
  }
}
