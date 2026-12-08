import SwiftUI

/// A small glossy bubble with a symbol in it, made like the theme's main
/// button: colour running into blue, light on the upper half, a bright rim.
/// It stands in front of a line of text to say at a glance what the line is
/// about. Decoration only, so VoiceOver passes over it.
struct AeroBubble: View {
  /// The name of an SF Symbol.
  let symbol: String
  /// The colour at the top of the bubble.
  let tone: Color
  var size: CGFloat = 30

  var body: some View {
    ZStack {
      Circle()
        .fill(
          LinearGradient(
            colors: [tone, AeroTheme.buttonBottom],
            startPoint: .top,
            endPoint: .bottom
          )
        )
      // The gloss on the upper half.
      Circle()
        .fill(
          LinearGradient(
            colors: [.white.opacity(0.50), .white.opacity(0.05), .clear],
            startPoint: .top,
            endPoint: .center
          )
        )
      Circle()
        .strokeBorder(.white.opacity(0.45), lineWidth: 1)
      Image(systemName: symbol)
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
    }
    .frame(width: size, height: size)
    .accessibilityHidden(true)
  }
}
