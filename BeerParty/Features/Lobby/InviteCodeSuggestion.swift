import Foundation

/// The invite code "Make Lobby" fills in before the host types anything.
///
/// A code is the only thing a stranger with an account needs to get into a
/// lobby, and a word the host makes up ("beer", "1234") is easy to guess. A
/// drawn code is not: six characters out of 31 give about 890 million codes.
/// The host can still replace it with their own. No UI, no network.
enum InviteCodeSuggestion {
  /// Capital letters and digits without the ones that are mistaken for each
  /// other when read aloud or copied from a screen: no 0 and O, no 1, I and L.
  static let alphabet: [Character] = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")

  static let length = 6

  /// A new code from the system's random numbers, which are fit for secrets.
  static func make() -> String {
    var generator = SystemRandomNumberGenerator()
    return make(using: &generator)
  }

  /// A new code from the generator given, so that tests can count on the
  /// result.
  static func make<Generator: RandomNumberGenerator>(using generator: inout Generator) -> String {
    var code = ""
    for _ in 0..<length {
      // `randomElement(using:)` draws every character with the same chance.
      if let character = alphabet.randomElement(using: &generator) {
        code.append(character)
      }
    }
    return code
  }
}
