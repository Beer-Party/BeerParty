import SwiftUI

/// The lobby screen's status line ("Added Beer.", "Couldn't add the drink. ...")
/// as a banner fixed to the bottom of the screen. It used to be the last row of
/// the form, far below the buttons that cause it, so it was usually off screen.
struct LobbyStatusBanner: View {
  let message: String
  let onDismiss: () -> Void

  var body: some View {
    HStack(alignment: .top, spacing: 10) {
      Text(message)
        .font(.footnote)
        .foregroundStyle(.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)

      Button(action: onDismiss) {
        Image(systemName: "xmark")
          .font(.caption.weight(.bold))
          .foregroundStyle(.secondary)
          .padding(6)
          .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Dismiss message")
    }
    .padding(.leading, 14)
    .padding(.trailing, 8)
    .padding(.vertical, 10)
    // Thicker glass than the form's rows: the form scrolls underneath, and the
    // message has to stay readable over it. No outline: aqua light on the
    // upper half and the shadow lift the banner off the form.
    .background {
      let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
      ZStack {
        shape.fill(.regularMaterial)
        shape.fill(
          LinearGradient(
            colors: [AeroTheme.aqua.opacity(0.16), .clear],
            startPoint: .top,
            endPoint: .bottom
          )
        )
      }
    }
    .shadow(color: .black.opacity(0.40), radius: 12, x: 0, y: 5)
    .padding(.horizontal, 14)
    .padding(.bottom, 8)
    .accessibilityElement(children: .contain)
  }
}
