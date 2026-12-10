import SwiftUI

/// The slideshow before the first sign-in: three pages, one promise each,
/// with a picture made of light and symbols. It takes the place of the four
/// switches the login screen had. Swipe or tap through; the last tap calls
/// `onAccepted` and closes the slideshow.
struct RequirementsTourView: View {
  let onAccepted: () -> Void

  @Environment(\.dismiss) private var dismiss
  @State private var tour = RequirementsTour()

  /// One colour of light per page.
  private static let tones: [Color] = [AeroTheme.aqua, AeroTheme.amber, AeroTheme.dusk]

  private func tone(for page: Int) -> Color {
    Self.tones[page % Self.tones.count]
  }

  var body: some View {
    ZStack {
      AeroBackground()

      VStack(spacing: 0) {
        HStack {
          Spacer()
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark")
              .font(.system(size: 14, weight: .bold))
              .foregroundStyle(.white.opacity(0.8))
              .frame(width: 36, height: 36)
              .background(Color.white.opacity(0.10), in: Circle())
          }
          .buttonStyle(.plain)
          .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)

        TabView(selection: $tour.page) {
          ForEach(RequirementsTour.pages) { page in
            RequirementsTourPage(
              page: page,
              tone: tone(for: page.id),
              isPromised: tour.promised.contains(page.id)
            )
            .tag(page.id)
          }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))

        dots
          .padding(.bottom, 18)

        Button(tour.buttonTitle) {
          var finished = false
          withAnimation(.easeInOut(duration: 0.3)) {
            finished = tour.confirmCurrentPage()
          }
          if finished {
            onAccepted()
            dismiss()
          }
        }
        .buttonStyle(AeroGlossButtonStyle())
        .font(.headline)
        .padding(.horizontal, 24)

        Text(RequirementsTour.disclaimer)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
          .padding(.horizontal, 28)
          .padding(.top, 12)
          .padding(.bottom, 14)
      }
    }
    .fontDesign(.rounded)
  }

  /// Where the user is: a long dot for the page on screen, in its colour.
  private var dots: some View {
    HStack(spacing: 6) {
      ForEach(RequirementsTour.pages) { page in
        Capsule()
          .fill(page.id == tour.page ? tone(for: page.id) : Color.white.opacity(0.22))
          .frame(width: page.id == tour.page ? 22 : 7, height: 7)
      }
    }
    .animation(.easeInOut(duration: 0.25), value: tour.page)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Page \(tour.progressLabel)")
  }
}

/// One page: the picture, then the title and the promise.
private struct RequirementsTourPage: View {
  let page: RequirementsTour.Page
  let tone: Color
  let isPromised: Bool

  var body: some View {
    ScrollView {
      VStack(spacing: 14) {
        RequirementsTourGraphic(page: page, tone: tone)

        Text(isPromised ? "PROMISED" : "PROMISE \(page.id + 1) OF \(RequirementsTour.pages.count)")
          .font(.caption.weight(.bold))
          .kerning(1.4)
          .foregroundStyle(tone)

        Text(page.title)
          .font(.system(size: 30, weight: .heavy, design: .rounded))
          .multilineTextAlignment(.center)

        Text(page.promise)
          .font(.body)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
      .padding(.horizontal, 28)
      .padding(.bottom, 12)
      .frame(maxWidth: .infinity)
    }
    .scrollBounceBehavior(.basedOnSize)
  }
}

/// The picture of a page: a glossy orb with the page's symbol, in a halo of
/// its colour, and three small symbols floating around it. Only shapes and
/// light; no lines.
private struct RequirementsTourGraphic: View {
  let page: RequirementsTour.Page
  let tone: Color

  /// Where the small symbols float, from the middle of the picture.
  private static let sideOffsets: [CGSize] = [
    CGSize(width: -108, height: -72),
    CGSize(width: 112, height: -28),
    CGSize(width: -78, height: 92)
  ]

  var body: some View {
    ZStack {
      Circle()
        .fill(
          RadialGradient(
            colors: [tone.opacity(0.45), .clear],
            center: .center,
            startRadius: 10,
            endRadius: 140
          )
        )
        .frame(width: 280, height: 280)

      Circle()
        .fill(tone.opacity(0.10))
        .frame(width: 216, height: 216)

      Circle()
        .fill(tone.opacity(0.14))
        .frame(width: 160, height: 160)

      Circle()
        .fill(
          LinearGradient(
            colors: [tone, AeroTheme.sky],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        )
        .overlay(
          // The gloss on the upper half, as on the main buttons.
          Circle()
            .fill(
              LinearGradient(
                colors: [.white.opacity(0.45), .white.opacity(0.04), .clear],
                startPoint: .top,
                endPoint: .center
              )
            )
        )
        .frame(width: 116, height: 116)
        .shadow(color: tone.opacity(0.6), radius: 24, x: 0, y: 8)

      Image(systemName: page.symbol)
        .font(.system(size: 46, weight: .semibold))
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)

      ForEach(Array(page.sideSymbols.prefix(Self.sideOffsets.count).enumerated()), id: \.offset) { index, name in
        Image(systemName: name)
          .font(.system(size: 17, weight: .semibold))
          .foregroundStyle(.white)
          .frame(width: 44, height: 44)
          .background(.ultraThinMaterial, in: Circle())
          .background(tone.opacity(0.25), in: Circle())
          .offset(Self.sideOffsets[index])
      }
    }
    .frame(height: 280)
    .accessibilityHidden(true)
  }
}
