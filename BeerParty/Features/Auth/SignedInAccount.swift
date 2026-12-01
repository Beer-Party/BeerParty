import Foundation

/// The words that tell a signed-in user which account this is. With three
/// ways to sign in (Apple, Google, an email code), someone who comes back
/// later has to know which one to use again: another address means a second,
/// empty account.
enum SignedInAccount {
  /// Apple's "Hide My Email" gives the app a made-up forwarding address at
  /// this domain. Showing it would tell the user nothing.
  static let appleRelayDomain = "privaterelay.appleid.com"

  /// The line shown before signing out. Only says what is certain: the
  /// address of the account, or that it is an Apple account with a hidden
  /// address. Which button was used for this session is not stored anywhere
  /// the app can rely on, so it is not guessed.
  static func line(email: String?) -> String {
    let address = (email ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard !address.isEmpty else {
      return "You are signed in."
    }
    if isAppleRelay(address) {
      return "You are signed in with Apple (your email is hidden)."
    }
    return "You are signed in as \(address)."
  }

  /// True for an address Apple made up to hide the real one.
  static func isAppleRelay(_ email: String) -> Bool {
    email.lowercased().hasSuffix("@" + appleRelayDomain)
  }
}
