import Foundation

/// This member's "Made it home" in one lobby: whether it has been said, and
/// whether it is on its way right now. It is said once per lobby
/// (`MadeItHomeOnce`), so a second tap, and a tap while the first is still
/// being sent, do nothing. No UI, no network: the lobby screen sends the
/// request and reports back.
struct MadeItHomeSend {
  /// True once this member has said "Made it home" in this lobby: found
  /// among the lobby's rows when the screen loads, or sent a moment ago.
  private(set) var hasSent = false
  /// True while the request is on its way.
  private(set) var isSending = false

  /// Asked before anything else: false when it has been said already, or is
  /// being sent.
  var maySend: Bool {
    !hasSent && !isSending
  }

  /// The lobby was loaded; `found` says whether its rows hold this member's
  /// "Made it home". Never back to false: a load that started before a send
  /// finished does not have the new row yet.
  mutating func loaded(found: Bool) {
    hasSent = hasSent || found
  }

  /// The request starts. False, and nothing changes, when `maySend` is
  /// false. After true, call `sent` when the request worked, and `finish`
  /// when it is over, whether it worked or not.
  mutating func begin() -> Bool {
    guard maySend else { return false }
    isSending = true
    return true
  }

  /// The request worked.
  mutating func sent() {
    hasSent = true
  }

  /// The request is over. After one that failed, the button works again.
  mutating func finish() {
    isSending = false
  }
}
