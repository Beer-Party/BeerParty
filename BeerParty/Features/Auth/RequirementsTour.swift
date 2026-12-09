import Foundation

/// The three promises a user makes before signing in, shown as a short
/// slideshow (`RequirementsTourView`): one promise per page, each confirmed
/// with a tap. This type holds the words and keeps count; it draws nothing.
struct RequirementsTour: Equatable {
  struct Page: Equatable, Identifiable {
    /// Also the page's position: 0, 1, 2.
    let id: Int
    /// The SF Symbol in the middle of the page's picture.
    let symbol: String
    /// Small symbols floating around it.
    let sideSymbols: [String]
    let title: String
    /// The promise itself, in the user's own voice.
    let promise: String
  }

  static let pages: [Page] = [
    Page(
      id: 0,
      symbol: "car.fill",
      sideSymbols: ["key.fill", "figure.walk", "moon.stars.fill"],
      title: "Don't drink and drive",
      promise: "I will not drink and drive."
    ),
    Page(
      id: 1,
      symbol: "drop.fill",
      sideSymbols: ["heart.fill", "waveform.path.ecg", "bed.double.fill"],
      title: "Know your limit",
      promise: "I will not become a danger to myself or others by way of overintoxication."
    ),
    Page(
      id: 2,
      symbol: "person.3.fill",
      sideSymbols: ["hand.raised.fill", "house.fill", "location.fill"],
      title: "Look after your crew",
      promise: "I will look after other members within my lobby and ensure their safety."
    )
  ]

  /// Said on the login screen and under every page.
  static let disclaimer =
    "This app does not provide medically accurate information about how intoxicated you are."

  /// The page on screen. Changes with a swipe as well as with the button.
  var page = 0
  /// The pages whose promise has been made.
  private(set) var promised: Set<Int> = []

  var allPromised: Bool {
    promised.count == Self.pages.count
  }

  /// True when the promise on the page on screen is the only one missing.
  var nextTapFinishes: Bool {
    promised.union([page]).count == Self.pages.count
  }

  /// What the button says on the page on screen.
  var buttonTitle: String {
    if promised.contains(page) && !allPromised {
      return "Next"
    }
    return nextTapFinishes ? "I promise. Let's go" : "I promise"
  }

  /// "1 of 3", for the line above the title and for VoiceOver.
  var progressLabel: String {
    "\(page + 1) of \(Self.pages.count)"
  }

  /// A tap on the button: the promise on this page is made. Goes on to the
  /// first page whose promise is still missing (a swipe can skip pages, a tap
  /// cannot) and answers true once all three are made.
  mutating func confirmCurrentPage() -> Bool {
    promised.insert(page)
    if let open = Self.pages.map(\.id).first(where: { !promised.contains($0) }) {
      page = open
      return false
    }
    return true
  }
}
