import SwiftUI

/// The "Widget" section of the lobby screen: the "Lock Screen Quick Add" switch
/// and a line describing the custom button. It only shows them; the lobby
/// screen starts and ends the Live Activity when the user taps the switch.
/// The lobby screen shows this section only while the lobby is open.
struct QuickAddWidgetSection: View {
  @Binding var isEnabled: Bool
  /// The fifth Lock Screen button, made from a manually added drink, if any.
  let customPreset: QuickAddDrinkPreset?
  /// Called with the new value when the user taps the switch. Not called when
  /// the lobby screen sets the switch itself (a lobby opened with quick add
  /// already on, a refusal, a lobby seen closing).
  let onEnabledChange: (Bool) -> Void

  /// Shown when the switch is turned on while Live Activities are switched
  /// off for the app in Settings; the lobby screen then puts the switch back.
  static let activitiesSwitchedOffMessage =
    "Live Activities are switched off for BeerParty, so nothing can be shown on the Lock Screen. "
    + "Allow them in the Settings app under BeerParty, then switch this on again."

  /// The binding the switch itself writes through. A switch only writes when
  /// the user taps it, so `onTap` hears taps and nothing else. Watching the
  /// value instead (`onChange`) also reported the lobby screen's own setting:
  /// every visit to a lobby with quick add on said "Widget quick add
  /// activated." (U18).
  static func tapBinding(
    _ isEnabled: Binding<Bool>,
    onTap: @escaping (Bool) -> Void
  ) -> Binding<Bool> {
    Binding(
      get: { isEnabled.wrappedValue },
      set: { enabled in
        guard enabled != isEnabled.wrappedValue else { return }
        isEnabled.wrappedValue = enabled
        onTap(enabled)
      }
    )
  }

  var body: some View {
    Section("Widget") {
      Toggle(
        "Lock Screen Quick Add",
        isOn: Self.tapBinding($isEnabled, onTap: onEnabledChange)
      )

      if let customPreset {
        Text("Custom button: \(customPreset.name) • \(customPreset.volumeMl, specifier: "%.0f") ml • \(customPreset.abv, specifier: "%.1f")%")
          .font(.footnote)
          .foregroundStyle(.secondary)
      } else {
        Text("Add a manual drink with “Use as widget custom button” enabled to show a fifth widget button.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
