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

  /// How much a button stands out. The app has one accent, aqua: the main
  /// action is the glossy aqua button, every other one is plain glass. No
  /// button has a colour of its own; the one that cannot be undone for
  /// anybody is told by the colour of its words alone.
  enum Emphasis: Equatable {
    /// The glossy aqua button.
    case main
    /// Plain glass, white words.
    case quiet
    /// Plain glass, the words in the theme's warning tone.
    case warning
  }

  /// "Made it home" is what the section is for. "Delete Lobby" removes the
  /// lobby and everything in it for every member. "Closing Time" and "Leave
  /// Lobby" ask for a second tap, but need no colour.
  static func emphasis(for kind: Kind) -> Emphasis {
    switch kind {
    case .madeItHome: return .main
    case .closingTime, .leaveLobby: return .quiet
    case .deleteLobby: return .warning
    }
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
