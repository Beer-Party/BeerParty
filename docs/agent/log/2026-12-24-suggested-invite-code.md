# 2026-12-24: S20 step 1, "Make Lobby" opens with a code nobody can guess

- Before: the invite code field was empty and took any four characters
  the host typed, so open lobbies are called "beer" or "1234". Once S11
  step 2 is applied the code is the only thing between a stranger with
  an account and a lobby's positions, drinks and body values.
- Now: the field already holds a code when the form opens: six
  characters drawn by `SystemRandomNumberGenerator` from 31 capital
  letters and digits (no 0/O, no 1/I/L), about 890 million codes.
  `InviteCodeSuggestion.make()` in
  `Features/Lobby/InviteCodeSuggestion.swift`; the form's field starts
  with it. The host can still clear it and type their own (four
  characters or more, as before). The footer now reads: "Friends join
  with the invite code. A code nobody can guess keeps strangers out. If
  you type your own, use at least 4 characters."
- Capital letters, because they are easier to read out; joining does
  not mind the case (U10), so a friend may type them small.
- Not changed: joining, the check for a code already in use (a drawn
  code hitting an open lobby's code is as good as impossible, and the
  form would say "already in use" as for any other), old lobbies.
- Nine new tests in `InviteCodeSuggestionTests`: length, only
  characters of the alphabet, the five left out, no character twice,
  nothing in a code that joining would have to escape, the same
  numbers give the same code, 500 codes all differ, every character is
  drawn.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone:
  - "Make Lobby": the invite code field holds six capital letters and
    digits; opening the form again gives another code.
  - Create a lobby with it and join from a second phone, typing the
    code in small letters.
  - Clear the field and type your own code: "Create" works from four
    characters on.
  - The footer fits under the fields without being cut off.
- Backlog: S20 stays open; its heading and last lines say step 1 is
  done. Step 2 (counting failed attempts, a migration file) is next
  for this item; step 3 waits for B5 step 4.
