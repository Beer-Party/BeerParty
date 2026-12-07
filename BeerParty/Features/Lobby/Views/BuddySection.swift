import SwiftUI

/// The "Buddy" section of the lobby screen: the picker for another member and
/// how the current user's BAC compares with theirs. It only shows them; the
/// lobby screen works out the comparison (`BuddyComparison`).
struct BuddySection: View {
  /// False while the current user is the only member with a BAC value.
  let hasOtherMembers: Bool
  /// The members that can be chosen: everyone but the current user.
  let candidates: [MemberBACSnapshot]
  @Binding var selectedBuddyID: UUID?
  /// nil while no buddy is chosen.
  let comparison: BuddyComparisonData?

  var body: some View {
    Section("Buddy") {
      if !hasOtherMembers {
        HStack(spacing: 10) {
          bubble(symbol: "person.2.fill", tone: AeroTheme.aqua)
            .opacity(0.55)
          Text("Buddy comparison appears once another member joins.")
            .foregroundStyle(.secondary)
        }
      } else {
        Picker("Buddy", selection: $selectedBuddyID) {
          Text("None").tag(UUID?.none)
          ForEach(candidates) { buddy in
            Text(buddy.nickname).tag(Optional(buddy.userId))
          }
        }
        .tint(AeroTheme.aqua)

        if let comparison {
          comparisonPane(comparison)
        }
      }
    }
  }

  /// The headline with its sign, and the two numbers side by side.
  private func comparisonPane(_ comparison: BuddyComparisonData) -> some View {
    let tone = Self.tone(for: comparison.standing)
    return VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 10) {
        bubble(symbol: Self.symbol(for: comparison.standing), tone: tone)
        Text(comparison.headline)
          .font(.subheadline.bold())
          .fixedSize(horizontal: false, vertical: true)
      }

      HStack(alignment: .top, spacing: 10) {
        figure(
          value: String(format: "%.2f‰", comparison.bacGap),
          caption: "BAC difference",
          tone: tone
        )
        figure(
          value: String(format: "%.2f", comparison.standardBeerGap),
          caption: comparison.standardBeerCaption,
          tone: tone
        )
      }
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(comparison.spokenSummary)
  }

  /// One number in a small pane of glass, with its meaning underneath.
  private func figure(value: String, caption: String, tone: Color) -> some View {
    let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
    return VStack(alignment: .leading, spacing: 2) {
      Text(value)
        .font(.title3.weight(.semibold))
        .monospacedDigit()
        .foregroundStyle(tone)
      Text(caption)
        .font(.caption)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, 12)
    .padding(.vertical, 8)
    .background(Color.white.opacity(0.06), in: shape)
    .overlay(
      shape
        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        .allowsHitTesting(false)
    )
  }

  /// A small glossy bubble with a symbol, made like the theme's main button.
  private func bubble(symbol: String, tone: Color) -> some View {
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
    .frame(width: 30, height: 30)
    .accessibilityHidden(true)
  }

  /// Aqua for ahead and behind alike (neither is "good"), green for level.
  private static func tone(for standing: BuddyStanding) -> Color {
    switch standing {
    case .ahead, .behind:
      return AeroTheme.aqua
    case .level:
      return AeroTheme.leaf
    }
  }

  private static func symbol(for standing: BuddyStanding) -> String {
    switch standing {
    case .ahead:
      return "arrow.up.right"
    case .behind:
      return "arrow.down.right"
    case .level:
      return "equal"
    }
  }
}
