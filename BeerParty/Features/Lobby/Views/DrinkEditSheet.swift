import SwiftUI

/// The "Edit Drink" sheet of the lobby screen. It only shows the form: the lobby
/// screen owns the draft and does the saving.
struct DrinkEditSheet: View {
  @Binding var draft: DrinkDraft
  let isSaving: Bool
  /// False once the drink can no longer be changed (15 minutes, or lobby closed).
  let canModify: Bool
  let onCancel: () -> Void
  let onSave: () -> Void

  var body: some View {
    NavigationStack {
      Form {
        Section {
          TextField("Drink name", text: $draft.name)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()

          TextField("Volume (ml)", text: $draft.volumeText)
            .keyboardType(.decimalPad)

          TextField("ABV (%)", text: $draft.abvText)
            .keyboardType(.decimalPad)

          if let limitMessage = draft.limitMessage {
            Text(limitMessage)
              .font(.footnote)
              .foregroundStyle(AeroTheme.coral)
          }
        } header: {
          Text("Drink Details")
        } footer: {
          Text("Drinks can be edited or deleted for 15 minutes after they are added.")
        }
        .aeroRows()

        // The two actions below the fields, as on the "Join Lobby" and "Make
        // Lobby" sheets: the glossy main button and a glass one. Each has its
        // own button style, so a tap reaches only the button under it.
        Section {
          HStack(spacing: 10) {
            Button("Cancel", action: onCancel)
              .buttonStyle(LiquidGlassButtonStyle())
              .foregroundStyle(.white)
              .disabled(isSaving)

            Button(isSaving ? "Saving..." : "Save", action: onSave)
              .buttonStyle(AeroGlossButtonStyle())
              .disabled(isSaving || !draft.canSubmit || !canModify)
          }
          .listRowInsets(EdgeInsets())
          .listRowBackground(Color.clear)
        }
      }
      // The same look as the lobby screen behind it: rounded type, glass rows
      // on the Aero background.
      .fontDesign(.rounded)
      .scrollContentBackground(.hidden)
      .background {
        AeroBackground()
      }
      .navigationTitle("Edit Drink")
      .navigationBarTitleDisplayMode(.inline)
      .presentationDragIndicator(.visible)
    }
  }
}
