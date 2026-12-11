import SwiftUI

/// The four drink buttons fixed to the top of an open lobby: beer, wine,
/// shot and water, the same drinks with the same amounts as the Lock Screen
/// buttons. It only shows them; the lobby screen adds the drink. The lobby
/// screen lays the bar over its form and keeps an empty row of the bar's
/// height at the top of the form.
struct QuickAddBar: View {
  /// True while a drink is being added.
  let isDisabled: Bool
  let onAdd: (QuickAddDrinkPreset) -> Void

  private let columns = [
    GridItem(.flexible(), spacing: 12),
    GridItem(.flexible(), spacing: 12)
  ]

  var body: some View {
    LazyVGrid(columns: columns, spacing: 8) {
      ForEach(QuickAddDrinkPreset.defaults, id: \.id) { preset in
        button(for: preset)
          .disabled(isDisabled)
      }
    }
    .padding(.horizontal, 14)
    .padding(.top, 6)
    .background(Color.clear)
  }

  private func button(for preset: QuickAddDrinkPreset) -> some View {
    Button {
      onAdd(preset)
    } label: {
      Text(preset.emoji ?? preset.name)
        .font(.system(size: 34))
        .frame(maxWidth: .infinity)
        .frame(height: 60)
    }
    .buttonStyle(GlassButtonStyle())
    .accessibilityLabel(preset.accessibilityLabel)
    .shadow(color: AeroTheme.aqua.opacity(0.25), radius: 8, x: 0, y: 3)
  }
}
