import Foundation

/// What the lobby screen does with the answer to "what are this user's
/// location sharing settings?". The screen asks at every load, also on
/// pull-to-refresh. A request that failed says nothing about the settings:
/// taking it for "sharing off" would stop the sharing of someone walking home
/// with a weak signal, and remove their position from the map, without a
/// word. No UI, no network.
enum LocationSettingsLoad {
  enum Step: Equatable {
    /// The request worked: these are the settings.
    case use(LocationSharingSettings)
    /// The request failed, but an earlier one on this screen worked (or the
    /// user set the switches by hand): switches and tracking stay as they are.
    case keepEarlier
    /// The request failed and nothing is known yet: the switches stay as
    /// they are shown, tracking is not touched, the stored position is left
    /// alone, and the user is told.
    case unknown

    /// Whether tracking may be started or stopped to match the switches.
    /// Not while the switches only show a guess.
    var appliesToTracking: Bool {
      self != .unknown
    }
  }

  static let unknownMessage = "Couldn't load your location setting. Pull down to try again."

  /// - Parameters:
  ///   - loaded: the settings, or nil when the request failed.
  ///   - hasEarlierSettings: true once the settings are known on this screen.
  static func step(loaded: LocationSharingSettings?, hasEarlierSettings: Bool) -> Step {
    if let loaded {
      return .use(loaded)
    }
    return hasEarlierSettings ? .keepEarlier : .unknown
  }
}
