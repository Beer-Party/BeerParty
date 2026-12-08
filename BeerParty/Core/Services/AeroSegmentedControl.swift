import SwiftUI

/// A choice between a few short options, side by side on a track of dark
/// glass; the chosen one is a glossy aqua pill like the theme's main button.
/// It stands where the system's grey segmented control would.
struct AeroSegmentedControl<Value: Hashable>: View {
  struct Option: Identifiable {
    let value: Value
    /// The short word on the control.
    let label: String
    /// What VoiceOver says for it.
    let spokenLabel: String

    var id: Value { value }
  }

  /// What the choice is about; only VoiceOver says it.
  let title: String
  let options: [Option]
  @Binding var selection: Value

  var body: some View {
    HStack(spacing: 4) {
      ForEach(options) { option in
        segment(option)
      }
    }
    .padding(4)
    .background(AeroTheme.abyss.opacity(0.35), in: Capsule())
    .overlay(
      Capsule()
        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        .allowsHitTesting(false)
    )
    .accessibilityElement(children: .contain)
    .accessibilityLabel(title)
  }

  private func segment(_ option: Option) -> some View {
    let isSelected = option.value == selection
    return Button {
      selection = option.value
    } label: {
      Text(option.label)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(isSelected ? Color.white : AeroTheme.chartLabel)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background {
          if isSelected {
            selectedPill
          }
        }
        .contentShape(Capsule())
    }
    // Plain, so that inside a form row each option takes its own tap.
    .buttonStyle(.plain)
    .accessibilityLabel(option.spokenLabel)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private var selectedPill: some View {
    Capsule()
      .fill(
        LinearGradient(
          colors: [AeroTheme.buttonTop, AeroTheme.buttonBottom],
          startPoint: .top,
          endPoint: .bottom
        )
      )
      .overlay(
        // The gloss on the upper half.
        Capsule()
          .fill(
            LinearGradient(
              colors: [.white.opacity(0.38), .white.opacity(0.06), .clear],
              startPoint: .top,
              endPoint: .center
            )
          )
      )
      .overlay(
        Capsule()
          .strokeBorder(.white.opacity(0.45), lineWidth: 1)
      )
      .shadow(color: AeroTheme.aqua.opacity(0.40), radius: 6, x: 0, y: 2)
  }
}
