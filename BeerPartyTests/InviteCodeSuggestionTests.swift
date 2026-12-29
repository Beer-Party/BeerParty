import XCTest
@testable import BeerParty

@MainActor
final class InviteCodeSuggestionTests: XCTestCase {

  /// Gives the same numbers in the same order every time.
  private struct CountingGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
      // SplitMix64: spreads a counter over all 64 bits.
      state &+= 0x9E37_79B9_7F4A_7C15
      var value = state
      value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
      value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
      return value ^ (value >> 31)
    }
  }

  func testACodeHasSixCharacters() {
    XCTAssertEqual(InviteCodeSuggestion.make().count, 6)
  }

  func testACodeIsLongEnoughForMakeLobby() {
    // "Make Lobby" asks for at least four characters.
    XCTAssertGreaterThanOrEqual(InviteCodeSuggestion.length, 4)
  }

  func testACodeOnlyHoldsCharactersOfTheAlphabet() {
    let allowed = Set(InviteCodeSuggestion.alphabet)
    for _ in 0..<200 {
      let code = InviteCodeSuggestion.make()
      XCTAssertTrue(code.allSatisfy { allowed.contains($0) }, code)
    }
  }

  func testTheAlphabetLeavesOutWhatIsMistakenForEachOther() {
    let alphabet = Set(InviteCodeSuggestion.alphabet)
    for character in "0O1IL" {
      XCTAssertFalse(alphabet.contains(character), String(character))
    }
  }

  func testTheAlphabetHoldsNoCharacterTwice() {
    XCTAssertEqual(
      Set(InviteCodeSuggestion.alphabet).count,
      InviteCodeSuggestion.alphabet.count
    )
    XCTAssertEqual(InviteCodeSuggestion.alphabet.count, 31)
  }

  func testACodeNeedsNoTrimmingOrEscaping() {
    // Joining compares the typed code with `ilike`; "%", "_" and "\" would
    // have to be escaped, and spaces are cut off by both forms.
    for character in InviteCodeSuggestion.alphabet {
      XCTAssertTrue(character.isASCII)
      XCTAssertTrue(character.isLetter || character.isNumber, String(character))
    }
    let code = InviteCodeSuggestion.make()
    XCTAssertEqual(LobbyInvite.caseInsensitivePattern(for: code), code)
  }

  func testTheSameNumbersGiveTheSameCode() {
    var first = CountingGenerator(state: 42)
    var second = CountingGenerator(state: 42)
    XCTAssertEqual(
      InviteCodeSuggestion.make(using: &first),
      InviteCodeSuggestion.make(using: &second)
    )
  }

  func testCodesDifferFromEachOther() {
    var generator = CountingGenerator(state: 7)
    var codes = Set<String>()
    for _ in 0..<500 {
      codes.insert(InviteCodeSuggestion.make(using: &generator))
    }
    // 500 draws out of 890 million: two equal codes would mean the draw is
    // broken, not bad luck.
    XCTAssertEqual(codes.count, 500)
  }

  func testEveryCharacterOfTheAlphabetIsDrawn() {
    var generator = CountingGenerator(state: 1)
    var seen = Set<Character>()
    for _ in 0..<500 {
      seen.formUnion(InviteCodeSuggestion.make(using: &generator))
    }
    XCTAssertEqual(seen, Set(InviteCodeSuggestion.alphabet))
  }
}
