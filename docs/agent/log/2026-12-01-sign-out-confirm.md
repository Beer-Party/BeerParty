# 2026-12-01: issue #70, "Sign Out" asks first and names the account

- Asked for in issue #70 by an owner ("other sign in methods ... Should be
  like a proper app"). Apple (#76) and the email code (#78) are merged.
  Nobody has said in the issue which further methods are wanted, so this
  run did not add a fourth. It fixes two things that having three methods
  made worse:
  - "Sign Out" on the hub signed out on a single tap. It sits in the top
    corner, next to nothing else, and a slip ends the session, the Lock
    Screen buttons and the remembered nickname.
  - Nothing in the app said which account is signed in. Someone who comes
    back a week later has to remember whether it was Apple, Google or
    which address; the wrong choice silently makes a second, empty
    account (see the logs of #76 and #78).
- `PreLobbyView`: "Sign Out" opens the system's question "Sign out?" with
  one line naming the account, a red "Sign Out" and "Cancel". Signing out
  itself is unchanged.
- New `SignedInAccount` (no UI), with tests. The line is:
  - "You are signed in as anna@example.com." for an ordinary address;
  - "You are signed in with Apple (your email is hidden)." when the
    address is one of Apple's made-up forwarding addresses ("Hide My
    Email"), which would tell the user nothing;
  - "You are signed in." when the account has no address.
- A decision, say so if you want it otherwise: the line does not say
  "with Google" or "with an email code". The account only records the
  method it was created with, and one account can be reached by several
  (Google one day, a code to the same address the next), so that word
  could be wrong. The address is always right.
- The address is the user's own, read from the session that is already on
  the phone, shown only to that user and only in this question. It is not
  logged or sent anywhere.
- No new dependency, no database change.
- Still open under #70: further methods if you want them (say which in the
  issue), and deleting an account (S7, needs your decision).
- Tests: `SignedInAccountTests`.
- Verified: build and unit tests in CI. Nobody has seen the question on a
  screen yet.
- Human check on a device:
  - Hub, "Sign Out": the question appears with your address in it;
    "Cancel" (or a tap beside it) leaves you signed in; the red "Sign Out"
    signs out and shows the login screen.
  - Signed in with Apple and "Hide My Email": the line says "with Apple
    (your email is hidden)" and shows no address.
  - With Lock Screen quick add running: it ends after "Sign Out", not
    after "Cancel".
- Backlog: nothing to tick; the work is tracked in issue #70.
