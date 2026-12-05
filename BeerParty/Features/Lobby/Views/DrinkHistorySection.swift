import SwiftUI

/// The "Drink History" section of the lobby screen: the user's own drinks with
/// "Edit" and "Delete" on the ones that can still be changed. It only shows the
/// list; the lobby screen owns the drinks and does the editing and deleting.
struct DrinkHistorySection: View {
  /// The user's own drinks, newest first.
  let drinks: [LobbyDrink]
  @Binding var isExpanded: Bool
  /// The drink that is being saved or deleted right now, if any.
  let busyDrinkID: UUID?
  let canModify: (LobbyDrink) -> Bool
  let onEdit: (LobbyDrink) -> Void
  let onDelete: (LobbyDrink) -> Void

  var body: some View {
    Section("Drink History") {
      if drinks.isEmpty {
        HStack(spacing: 12) {
          bubble(symbol: "mug.fill", isAlcohol: true)
            .opacity(0.55)
          Text("No drinks logged yet.")
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
      } else {
        DisclosureGroup(
          isExpanded: $isExpanded,
          content: {
            ForEach(drinks) { drink in
              row(for: drink)
            }
          },
          label: {
            HStack(spacing: 8) {
              Text("My Drinks Tonight")
                .font(.headline)
              Text("\(drinks.count)")
                .font(.caption.bold().monospacedDigit())
                .foregroundStyle(AeroTheme.aqua)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(AeroTheme.aqua.opacity(0.18), in: Capsule())
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("My Drinks Tonight (\(drinks.count))")
          }
        )
        .tint(AeroTheme.aqua)
      }
    }
  }

  private func row(for drink: LobbyDrink) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 12) {
        bubble(symbol: drink.abv > 0 ? "mug.fill" : "drop.fill", isAlcohol: drink.abv > 0)

        VStack(alignment: .leading, spacing: 2) {
          Text(drink.name)
            .font(.subheadline.weight(.semibold))
          Text("\(drink.volumeMl, specifier: "%.0f") ml • \(drink.abv, specifier: "%.1f")%")
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer()
        Text(drink.consumedAt, format: .dateTime.hour().minute())
          .font(.caption.monospacedDigit())
          .foregroundStyle(.white.opacity(0.8))
          .padding(.horizontal, 8)
          .padding(.vertical, 3)
          .background(Color.white.opacity(0.10), in: Capsule())
      }

      if canModify(drink) {
        HStack(spacing: 8) {
          Button {
            onEdit(drink)
          } label: {
            chip("Edit", symbol: "pencil", tone: AeroTheme.aqua)
          }
          .buttonStyle(.borderless)
          .disabled(busyDrinkID == drink.id)

          Button(role: .destructive) {
            onDelete(drink)
          } label: {
            chip("Delete", symbol: "trash", tone: Self.warning)
          }
          .buttonStyle(.borderless)
          .disabled(busyDrinkID == drink.id)
        }
        .opacity(busyDrinkID == drink.id ? 0.5 : 1)
        // In line with the drink's name, under the bubble's right edge.
        .padding(.leading, 46)
      }
    }
    .padding(.vertical, 4)
  }

  /// The warm red for "Delete". The same tone as `AeroTheme.coral`, which
  /// pull request #107 adds; use that one here once both are merged.
  private static let warning = Color(red: 1.00, green: 0.42, blue: 0.46)

  /// A small glossy bubble with the drink's symbol, made like the theme's
  /// main button: blue with light on its upper half for a drink with
  /// alcohol, quiet glass for water and other drinks without.
  private func bubble(symbol: String, isAlcohol: Bool) -> some View {
    Image(systemName: symbol)
      .font(.system(size: 14, weight: .semibold))
      .foregroundStyle(isAlcohol ? Color.white : AeroTheme.aqua)
      .frame(width: 34, height: 34)
      .background(
        LinearGradient(
          colors: isAlcohol
            ? [AeroTheme.buttonTop, AeroTheme.buttonBottom]
            : [Color.white.opacity(0.16), Color.white.opacity(0.08)],
          startPoint: .top,
          endPoint: .bottom
        ),
        in: Circle()
      )
      .overlay(
        Circle()
          .fill(
            LinearGradient(
              colors: [.white.opacity(0.34), .white.opacity(0.05), .clear],
              startPoint: .top,
              endPoint: .center
            )
          )
          .allowsHitTesting(false)
      )
      .overlay(
        Circle()
          .strokeBorder(.white.opacity(0.40), lineWidth: 0.8)
          .allowsHitTesting(false)
      )
      .accessibilityHidden(true)
  }

  /// The face of a small action under a drink: a tinted capsule of glass.
  private func chip(_ title: String, symbol: String, tone: Color) -> some View {
    HStack(spacing: 5) {
      Image(systemName: symbol)
        .accessibilityHidden(true)
      Text(title)
    }
    .font(.caption.weight(.semibold))
    .foregroundStyle(tone)
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .background(tone.opacity(0.16), in: Capsule())
    .overlay(
      Capsule()
        .strokeBorder(tone.opacity(0.35), lineWidth: 0.8)
        .allowsHitTesting(false)
    )
  }
}
