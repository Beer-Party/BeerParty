import ActivityKit
import WidgetKit
import SwiftUI
import AppIntents

// LobbyQuickAddActivityAttributes is shared with the app:
// BeerParty/Core/Models/LockScreenQuickAdd.swift.

/// The colours of the app's look (`AeroTheme` in the app). The widget cannot
/// see the app's theme file, so the few tones it needs are repeated here;
/// keep them in step with `AppVisualTheme.swift`.
private enum LockScreenAero {
  static let abyss = Color(red: 0.02, green: 0.06, blue: 0.14)
  static let ocean = Color(red: 0.03, green: 0.20, blue: 0.34)
  static let aqua = Color(red: 0.20, green: 0.80, blue: 0.93)
  static let buttonTop = Color(red: 0.05, green: 0.52, blue: 0.74)
  static let buttonBottom = Color(red: 0.06, green: 0.36, blue: 0.78)
}

struct BeerPartyWidgetLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: LobbyQuickAddActivityAttributes.self) { context in
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 8) {
          Image(systemName: "mug.fill")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(LockScreenAero.aqua)
            .accessibilityHidden(true)

          Text(context.attributes.lobbyName)
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(.white)
            .lineLimit(1)

          Spacer(minLength: 8)

          // The activity only exists while quick add is on for an open lobby.
          // Aqua, as the "ACTIVE" pill in the app: the one accent.
          Text("LIVE")
            .font(.system(.caption2, design: .rounded).bold())
            .foregroundStyle(LockScreenAero.aqua)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(LockScreenAero.aqua.opacity(0.18), in: Capsule())
        }

        if (context.state.shouldShowMotionVote ?? false), let target = context.state.activeMotionTargetText {
          VStack(alignment: .leading, spacing: 6) {
            Text("Motion: \(target)")
              .font(.system(.subheadline, design: .rounded).weight(.semibold))
              .foregroundStyle(.white)
              .lineLimit(2)
            HStack(spacing: 8) {
              motionVoteButton("Aye 🏴‍☠️", .aye)
              motionVoteButton("Neigh 🐴", .neigh)
            }
          }
        }

        quickButtonRow(customPreset: context.state.lastCustomPreset)
      }
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(
        // Deep water with light from the upper left, as in the app.
        ZStack {
          LinearGradient(
            colors: [LockScreenAero.ocean, LockScreenAero.abyss],
            startPoint: .top,
            endPoint: .bottom
          )
          RadialGradient(
            colors: [LockScreenAero.aqua.opacity(0.30), .clear],
            center: .topLeading,
            startRadius: 0,
            endRadius: 220
          )
        }
      )
      .activityBackgroundTint(LockScreenAero.abyss.opacity(0.85))
      .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.center) {
          VStack(spacing: 8) {
            if (context.state.shouldShowMotionVote ?? false), let target = context.state.activeMotionTargetText {
              VStack(spacing: 6) {
                Text("Motion: \(target)")
                  .font(.caption.weight(.semibold))
                  .lineLimit(1)
                HStack(spacing: 8) {
                  motionVoteButton("Aye 🏴‍☠️", .aye)
                  motionVoteButton("Neigh 🐴", .neigh)
                }
              }
            }
            quickButtonRow(customPreset: context.state.lastCustomPreset)
          }
        }

        DynamicIslandExpandedRegion(.bottom) {
          EmptyView()
        }
      } compactLeading: {
        // The small island is not a place for buttons: iOS runs the buttons
        // of a Live Activity on the Lock Screen and in the expanded island
        // only, and a tap here opens the app. So both sides are pictures,
        // and nothing looks like a button that is not one (U25).
        Image(systemName: "mug.fill")
          .foregroundStyle(LockScreenAero.aqua)
          .accessibilityLabel("BeerParty lobby")
      } compactTrailing: {
        // Only says that a motion waits for a vote; a long press opens the
        // expanded island, which has "Aye" and "Neigh".
        if (context.state.shouldShowMotionVote ?? false), context.state.activeMotionTargetText != nil {
          Image(systemName: "hand.raised.fill")
            .foregroundStyle(LockScreenAero.aqua)
            .accessibilityLabel("A motion is open for voting")
        }
      } minimal: {
        Image(systemName: "mug.fill")
          .foregroundStyle(LockScreenAero.aqua)
      }
    }
  }

  @ViewBuilder
  private func quickButtonRow(customPreset: QuickAddDrinkPreset?) -> some View {
    HStack(spacing: 8) {
      quickButton("🍺", .beer, label: QuickAddDrinkPreset.beer.accessibilityLabel)
      quickButton("🍷", .wine, label: QuickAddDrinkPreset.wine.accessibilityLabel)
      quickButton("🥃", .shot, label: QuickAddDrinkPreset.shot.accessibilityLabel)
      quickButton("💧", .water, label: QuickAddDrinkPreset.water.accessibilityLabel)
      if let customPreset {
        // VoiceOver reads the custom drink's own name and amounts.
        quickButton("Custom", .custom, label: customPreset.accessibilityLabel)
      }
    }
  }

  @ViewBuilder
  private func motionVoteButton(_ title: String, _ choice: MotionVoteIntentChoice) -> some View {
    if #available(iOS 17.0, *) {
      Button(intent: CastMotionVoteIntent(vote: choice)) {
        Text(title)
          .font(.system(.caption, design: .rounded).weight(.semibold))
          .foregroundStyle(.white)
          .lineLimit(1)
          .padding(.horizontal, 12)
          .frame(height: 34)
          .background(voteButtonFill(for: choice), in: Capsule())
      }
      .buttonStyle(.plain)
    } else {
      Text(title)
        .font(.caption.weight(.semibold))
        .lineLimit(1)
    }
  }

  /// "Aye" is the glossy main button of the app, "Neigh" a pane of glass.
  private func voteButtonFill(for choice: MotionVoteIntentChoice) -> LinearGradient {
    switch choice {
    case .aye:
      return LinearGradient(
        colors: [LockScreenAero.buttonTop, LockScreenAero.buttonBottom],
        startPoint: .top,
        endPoint: .bottom
      )
    case .neigh:
      return LinearGradient(
        colors: [.white.opacity(0.18), .white.opacity(0.10)],
        startPoint: .top,
        endPoint: .bottom
      )
    }
  }

  /// - Parameter label: what VoiceOver reads instead of the emoji's name.
  @ViewBuilder
  private func quickButton(_ title: String, _ choice: QuickAddChoice, label: String) -> some View {
    if #available(iOS 17.0, *) {
      Button(intent: QuickAddDrinkIntent(preset: choice)) {
        Text(title)
          .font(title.count > 2 ? .caption.weight(.semibold) : .title3.weight(.semibold))
          .lineLimit(1)
          .minimumScaleFactor(0.7)
          .foregroundStyle(.white)
          .frame(minWidth: 52, minHeight: 52)
          .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
          .overlay(
            // The gloss: light on the upper half of the glass. No outline,
            // as in the app.
            RoundedRectangle(cornerRadius: 14, style: .continuous)
              .fill(
                LinearGradient(
                  colors: [.white.opacity(0.24), .white.opacity(0.03), .clear],
                  startPoint: .top,
                  endPoint: .center
                )
              )
          )
      }
      .buttonStyle(.plain)
      .accessibilityLabel(label)
    } else {
      Text(title)
        .font(title.count > 2 ? .caption.weight(.semibold) : .title3.weight(.semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(minWidth: 52, minHeight: 52)
        .background(Color.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityLabel(label)
    }
  }
}
