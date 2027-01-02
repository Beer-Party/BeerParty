import Foundation

#if canImport(ActivityKit)
import ActivityKit
#endif

struct QuickAddDrinkPreset: Codable, Hashable {
  let id: String
  let name: String
  let volumeMl: Double
  let abv: Double

  static let beer = QuickAddDrinkPreset(id: "beer", name: "Beer", volumeMl: 330, abv: 5)
  static let wine = QuickAddDrinkPreset(id: "wine", name: "Wine", volumeMl: 150, abv: 12)
  static let shot = QuickAddDrinkPreset(id: "shot", name: "Shot", volumeMl: 44, abv: 40)
  static let water = QuickAddDrinkPreset(id: "water", name: "Water", volumeMl: 250, abv: 0)

  static let defaults: [QuickAddDrinkPreset] = [.beer, .wine, .shot, .water]
}

extension QuickAddDrinkPreset {
  /// The picture on this drink's quick-add button. Nil for a custom drink,
  /// whose button shows words.
  var emoji: String? {
    switch id {
    case "beer": return "🍺"
    case "wine": return "🍷"
    case "shot": return "🥃"
    case "water": return "💧"
    default: return nil
    }
  }

  /// What VoiceOver reads for this drink's quick-add button, for example
  /// "Add Beer, 330 millilitres, 5 percent". Without it VoiceOver reads the
  /// emoji's own name ("beer mug"), with no word that a tap adds a drink at
  /// once, or how much. A drink without alcohol gets no percent.
  var accessibilityLabel: String {
    let unit = volumeMl == 1 ? "millilitre" : "millilitres"
    var label = "Add \(name), \(Self.spoken(volumeMl)) \(unit)"
    if abv > 0 {
      label += ", \(Self.spoken(abv)) percent"
    }
    return label
  }

  /// "330" for 330.0 and "12.5" for 12.5: no ".0" for VoiceOver to read out.
  private static func spoken(_ value: Double) -> String {
    String(format: "%g", value)
  }
}

/// Why a Lock Screen quick-add action did not work, and the sentence shown for
/// it. The dialog appears on the Lock Screen, so it says what to do and never
/// shows a status code or the server's reply.
enum QuickAddFailure: Error, Equatable {
  /// The saved sign-in is no longer accepted. Opening the app renews it.
  case signInExpired
  case offline
  case other

  static let noLobbyMessage = "No lobby is active. Open a lobby in BeerParty first."

  static func from(statusCode: Int) -> QuickAddFailure {
    statusCode == 401 ? .signInExpired : .other
  }

  static func from(error: Error) -> QuickAddFailure {
    if let failure = error as? QuickAddFailure {
      return failure
    }
    guard let urlError = error as? URLError else {
      return .other
    }
    switch urlError.code {
    case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed,
         .internationalRoamingOff, .timedOut, .cannotFindHost, .cannotConnectToHost,
         .dnsLookupFailed:
      return .offline
    default:
      return .other
    }
  }

  /// - Parameter action: what was attempted, worded to follow "Couldn't", for
  ///   example "add the drink".
  func message(couldNot action: String) -> String {
    switch self {
    case .signInExpired:
      return "Couldn't \(action). Open BeerParty, then try again."
    case .offline:
      return "Couldn't \(action). You seem to be offline."
    case .other:
      return "Couldn't \(action). Please try again."
    }
  }
}

struct LobbyQuickAddContext: Codable {
  let lobbyID: UUID
  let lobbyName: String
  let userID: UUID
  let accessToken: String
  let supabaseURL: String
  let supabaseAnonKey: String
  let lastCustomPreset: QuickAddDrinkPreset?
  let activeMotionID: UUID?
  let activeMotionTargetText: String?
  let shouldShowMotionVote: Bool?
  let updatedAt: Date

  /// The same context without the vote buttons: after a vote from the Lock
  /// Screen, or when voting turned out to be over. The app writes the context
  /// again, with the buttons if a new motion needs them, the next time the
  /// lobby screen refreshes.
  func hidingMotionVote(now: Date) -> LobbyQuickAddContext {
    LobbyQuickAddContext(
      lobbyID: lobbyID,
      lobbyName: lobbyName,
      userID: userID,
      accessToken: accessToken,
      supabaseURL: supabaseURL,
      supabaseAnonKey: supabaseAnonKey,
      lastCustomPreset: lastCustomPreset,
      activeMotionID: activeMotionID,
      activeMotionTargetText: activeMotionTargetText,
      shouldShowMotionVote: false,
      updatedAt: now
    )
  }
}

/// Whether a vote on a motion still counts, as far as one quick request can
/// tell. Used by the Lock Screen vote buttons, which only an open lobby screen
/// would otherwise take away.
enum MotionVotingState: Equatable {
  case open
  /// The motion has been decided, its voting time has run out, or it is gone
  /// together with its lobby.
  case over
  /// No answer: offline, sign-in expired, or a reply that could not be read.
  case unknown

  static let overMessage = "Voting on this motion is over."
  /// Shown in the app between the end of the voting time and the result.
  static let countingMessage = "Voting is over. Counting..."
  /// The columns the Lock Screen asks for.
  static let selectColumns = "status,voting_closes_at"

  /// True from the moment the voting time ends. The database refuses every
  /// vote from then on, also while the motion still says "active" (it stays
  /// so until a phone with the lobby open asks for the count).
  static func isTimeUp(closesAt: Date, now: Date) -> Bool {
    now >= closesAt
  }

  /// Reads the answer to
  /// `GET /rest/v1/motions?select=status,voting_closes_at&id=eq.<motion id>`.
  /// An "active" motion whose voting time has passed is over. Without a
  /// readable time the status alone decides, as before.
  static func from(statusCode: Int, body: Data, now: Date = Date()) -> MotionVotingState {
    guard (200..<300).contains(statusCode),
          let rows = try? JSONDecoder().decode([Row].self, from: body)
    else {
      return .unknown
    }

    guard let row = rows.first else { return .over }
    guard row.status == "active" else { return .over }
    if let closesAt = row.votingClosesAt.flatMap({ DatabaseTimestamp.date(from: $0) }),
       isTimeUp(closesAt: closesAt, now: now)
    {
      return .over
    }
    return .open
  }

  private struct Row: Decodable {
    let status: String
    let votingClosesAt: String?

    enum CodingKeys: String, CodingKey {
      case status
      case votingClosesAt = "voting_closes_at"
    }
  }
}

/// Whether drinks can still be added to a lobby, as far as one quick request can
/// tell. Used by the Lock Screen quick-add, which has no lobby screen to ask.
enum LobbyOpenState: Equatable {
  case open
  case closed
  /// The request worked and returned no lobby: its host deleted it.
  case gone
  /// No answer: offline, sign-in expired, or a reply that could not be read.
  case unknown

  static let goneMessage = "This lobby was deleted by its host."

  /// The app closes a lobby the next time it is opened after this long.
  static let maximumOpenDuration: TimeInterval = 24 * 3600

  /// Reads the answer to
  /// `GET /rest/v1/lobbies?select=is_active,created_at&id=eq.<lobby id>`.
  static func from(statusCode: Int, body: Data, now: Date) -> LobbyOpenState {
    guard (200..<300).contains(statusCode),
          let rows = try? JSONDecoder().decode([Row].self, from: body)
    else {
      return .unknown
    }

    guard let row = rows.first else { return .gone }

    guard row.isActive else { return .closed }

    if let createdAt = row.createdAt.flatMap({ DatabaseTimestamp.date(from: $0) }),
       now.timeIntervalSince(createdAt) >= maximumOpenDuration
    {
      return .closed
    }
    return .open
  }

  private struct Row: Decodable {
    let isActive: Bool
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
      case isActive = "is_active"
      case createdAt = "created_at"
    }
  }
}

/// What a Lock Screen drink button does once it knows the lobby's state.
enum LobbyQuickAddStep: Equatable {
  /// Send the drink. Also without an answer about the lobby: the database
  /// still refuses what it must.
  case addDrink
  /// Nothing can be added to this lobby again: forget the saved sign-in for
  /// the buttons, take the buttons away and show the sentence.
  case end(message: String)

  static let closedMessage = "This lobby is closed. Drinks can no longer be added."

  static func step(for state: LobbyOpenState) -> LobbyQuickAddStep {
    switch state {
    case .open, .unknown:
      return .addDrink
    case .closed:
      return .end(message: closedMessage)
    case .gone:
      return .end(message: LobbyOpenState.goneMessage)
    }
  }
}

/// A second tap on the same Lock Screen drink button, moments after the
/// first. Sending a drink takes up to 18 seconds on a slow connection and
/// the button looks the same all the while, so a second tap is the natural
/// thing to do; without this every tap is one more drink (B47).
enum QuickAddRepeat {
  /// Long enough for a double tap, too short for a real second drink.
  static let window: TimeInterval = 5
  static let key = "lobby.quickadd.lasttap"

  /// "This button, at this moment", noted before anything is sent.
  struct Tap: Codable, Equatable {
    let presetID: String
    let at: Date
  }

  /// True when `preset`'s button was tapped less than `window` seconds
  /// before `now`. A note from the future (the clock was set back) is not
  /// a repeat: better one drink too many than a button that stays dead.
  static func isRepeat(last: Tap?, preset: QuickAddDrinkPreset, now: Date) -> Bool {
    guard let last, last.presetID == preset.id else { return false }
    let elapsed = now.timeIntervalSince(last.at)
    return elapsed >= 0 && elapsed < window
  }

  /// The answer to a repeated tap. Nothing is sent for it.
  static func message(for preset: QuickAddDrinkPreset) -> String {
    "\(preset.name) was just added."
  }

  static func lastTap(in defaults: UserDefaults?) -> Tap? {
    guard let data = defaults?.data(forKey: key) else { return nil }
    return try? JSONDecoder().decode(Tap.self, from: data)
  }

  static func note(_ tap: Tap, in defaults: UserDefaults?) {
    guard let defaults, let data = try? JSONEncoder().encode(tap) else { return }
    defaults.set(data, forKey: key)
  }

  /// Takes `tap` away again after its drink could not be sent, so that
  /// "try again" works at once. A newer note (another button, tapped
  /// meanwhile) is left alone.
  static func forget(_ tap: Tap, in defaults: UserDefaults?) {
    guard lastTap(in: defaults) == tap else { return }
    defaults?.removeObject(forKey: key)
  }
}

/// Reads a time as the database sends it (a `timestamptz` column, for example
/// "2026-11-28T20:15:30.123456+00:00"), with or without fractions of a second.
/// The one place for this: the app and the Lock Screen buttons both use it.
enum DatabaseTimestamp {
  private static let withFractions: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter
  }()

  private static let withoutFractions: ISO8601DateFormatter = {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter
  }()

  /// Nil when the text is not such a time.
  static func date(from raw: String) -> Date? {
    if let date = withFractions.date(from: raw) {
      return date
    }
    return withoutFractions.date(from: raw)
  }
}

enum LobbyQuickAddStore {
  static let appGroupID = "group.com.beerparty.shared"
  static let key = "lobby.quickadd.context"
  static let customPresetKeyPrefix = "lobby.quickadd.custom."

  static func customPresetKey(lobbyID: UUID) -> String {
    "\(customPresetKeyPrefix)\(lobbyID.uuidString)"
  }

  /// Removes the saved context, which holds the signed-in user's access token.
  /// The custom drink presets are kept: they hold no account data.
  static func removeContext(from defaults: UserDefaults?) {
    defaults?.removeObject(forKey: key)
  }

  static func saveContext(_ context: LobbyQuickAddContext, to defaults: UserDefaults?) {
    guard let defaults, let data = try? JSONEncoder().encode(context) else { return }
    defaults.set(data, forKey: key)
  }

  static func loadContext(from defaults: UserDefaults?) -> LobbyQuickAddContext? {
    guard let data = defaults?.data(forKey: key) else { return nil }
    return try? JSONDecoder().decode(LobbyQuickAddContext.self, from: data)
  }
}

#if canImport(ActivityKit)
struct LobbyQuickAddActivityAttributes: ActivityAttributes {
  struct ContentState: Codable, Hashable {
    let presets: [QuickAddDrinkPreset]
    let lastCustomPreset: QuickAddDrinkPreset?
    let activeMotionID: String?
    let activeMotionTargetText: String?
    let shouldShowMotionVote: Bool?
    let updatedAt: Date
  }

  let lobbyID: String
  let lobbyName: String
}
#endif
