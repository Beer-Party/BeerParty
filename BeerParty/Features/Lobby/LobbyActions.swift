import Foundation

/// What the "Lobby Actions" section of the lobby screen offers: which
/// buttons, with which words, and whether each can be tapped. The section
/// (`LobbyActionsSection`) only draws what this decides.
enum LobbyActions {
  enum Kind: Hashable {
    case madeItHome
    case closingTime
    case deleteLobby
    case leaveLobby
  }

  /// One button of the section.
  struct Item: Equatable {
    let kind: Kind
    let title: String
    let isDisabled: Bool
  }

  /// What the lobby screen knows when it draws the section.
  struct Situation: Equatable {
    var isCreator = false
    var isLobbyActive = true
    /// The current user is in the member list (their nickname is known).
    var hasNickname = true
    var hasSentMadeItHome = false
    var isSendingMadeItHome = false
    /// "Made it home" may still be sent (see `MadeItHomeWindow`).
    var canSendMadeItHome = true
    /// Closing, deleting or leaving is under way.
    var isLifecycleActionLoading = false
    /// The first of the two taps has been made.
    var isCloseArmed = false
    var isDeleteArmed = false
    var isLeaveArmed = false
  }

  /// True when the plain "You made it home" line stands in place of the
  /// "Made it home" button (see `MadeItHomeOnce`).
  static func showsMadeItHomeSentLine(for state: Situation) -> Bool {
    state.hasSentMadeItHome
  }

  /// The buttons, from top to bottom. The host can close the lobby (while it
  /// is open) and delete it; everyone else can leave it.
  static func items(for state: Situation) -> [Item] {
    var items: [Item] = []

    if !state.hasSentMadeItHome {
      items.append(
        Item(
          kind: .madeItHome,
          title: state.isSendingMadeItHome ? "Sending..." : "Made it home",
          isDisabled: state.isSendingMadeItHome || !state.canSendMadeItHome || !state.hasNickname
        )
      )
    }

    if state.isCreator {
      if state.isLobbyActive {
        items.append(
          Item(
            kind: .closingTime,
            title: state.isCloseArmed ? "Confirm Closing Time" : "Closing Time",
            isDisabled: state.isLifecycleActionLoading
          )
        )
      }
      items.append(
        Item(
          kind: .deleteLobby,
          title: state.isDeleteArmed ? "Confirm Delete Lobby" : "Delete Lobby",
          isDisabled: state.isLifecycleActionLoading
        )
      )
    } else {
      items.append(
        Item(
          kind: .leaveLobby,
          title: state.isLeaveArmed ? "Confirm Leave Lobby" : "Leave Lobby",
          isDisabled: state.isLifecycleActionLoading
        )
      )
    }

    return items
  }
}
