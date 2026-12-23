import Foundation

/// The words of the lobby screen's banner for each announcement, in one
/// place: the phones that hear of it through the polls, the phone that
/// announces a due motion itself and the sender of "Made it home"
/// (`MadeItHomeSharing.confirmation`) say the same sentence. No UI, no
/// network.
extension LobbyAnnouncement {
  var message: String {
    switch self {
    case .lobbyClosed:
      return "Lobby closed. Live BAC and location updates end in 5 hours."
    case .motionDue(let target):
      return "Motion time: Head towards \(target)."
    case .madeItHome(let nickname):
      return "\(nickname) is safely at the fortress of dreams."
    }
  }
}
