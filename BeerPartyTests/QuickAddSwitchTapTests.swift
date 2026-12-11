import SwiftUI
import XCTest
@testable import BeerParty

/// Stands in for the lobby screen: holds the switch's value and hears the taps.
private final class SwitchRecorder {
  var isOn = false
  var taps: [Bool] = []
}

@MainActor
final class QuickAddSwitchTapTests: XCTestCase {

  private func bindings(_ recorder: SwitchRecorder) -> (screen: Binding<Bool>, toggle: Binding<Bool>) {
    let screen = Binding(get: { recorder.isOn }, set: { recorder.isOn = $0 })
    let toggle = QuickAddWidgetSection.tapBinding(screen) { recorder.taps.append($0) }
    return (screen, toggle)
  }

  func testATapChangesTheValueAndIsReported() {
    let recorder = SwitchRecorder()
    let toggle = bindings(recorder).toggle

    toggle.wrappedValue = true
    XCTAssertTrue(recorder.isOn)
    XCTAssertEqual(recorder.taps, [true])

    toggle.wrappedValue = false
    XCTAssertFalse(recorder.isOn)
    XCTAssertEqual(recorder.taps, [true, false])
  }

  // Opening a lobby whose quick add is already on: the screen puts the
  // switch on itself. That is not a tap, so nothing is announced (U18).
  func testTheScreensOwnSettingIsNotReported() {
    let recorder = SwitchRecorder()
    let (screen, toggle) = bindings(recorder)

    screen.wrappedValue = true

    XCTAssertTrue(toggle.wrappedValue)
    XCTAssertEqual(recorder.taps, [])
  }

  // A refusal (Live Activities off, lobby closed): the screen puts the
  // switch back after the tap, and that is not reported as a second tap.
  func testPuttingTheSwitchBackAfterATapIsNotReported() {
    let recorder = SwitchRecorder()
    let (screen, toggle) = bindings(recorder)

    toggle.wrappedValue = true
    screen.wrappedValue = false

    XCTAssertFalse(toggle.wrappedValue)
    XCTAssertEqual(recorder.taps, [true])
  }

  func testWritingTheSameValueAgainIsNotATap() {
    let recorder = SwitchRecorder()
    let toggle = bindings(recorder).toggle

    toggle.wrappedValue = false

    XCTAssertEqual(recorder.taps, [])
  }
}
