# 2026-12-02: issue #70, a way back out of the first profile screen

- Asked for in issue #70 by an owner ("other sign in methods ... Should be
  like a proper app"). Apple (#76) and the email code (#78) are merged, and
  nobody has said in the issue which further methods are wanted, so this
  run did not add a fourth. It closes a dead end that three methods opened.
- The dead end: someone who used Google last week and taps "Continue with
  Apple" today (or types another address) does not get their account back.
  They get a new, empty one, and the app shows "Your Profile" (weight, age,
  gender). That screen had no way out. The only way on was to fill in a
  profile for an account nobody wanted, reach the hub, and sign out there.
- `ProfileSetupView`: on first-time setup only, a quiet line under "Save
  Profile": "Not the account you meant? Sign out". It signs out and the
  login screen comes back. "Edit Profile" (opened from the hub) does not
  show it; the hub has its own "Sign Out".
- `AuthViewModel.signOut()`: the same steps as the hub's own sign-out (end
  the Lock Screen buttons, sign out, read the session again). The hub's
  copy is left alone today because #100 edits the lines around it; a later
  run can make the hub call this one.
- No question is asked first: on this screen there is nothing to lose but
  the three fields just typed. An account without a profile stays behind in
  the user list of the Supabase project; deleting accounts is S7 (needs
  your decision).
- No new dependency, no database change.
- Not done here, for a later run: the "Couldn't load your profile" screen
  (`RootView`) has no "Sign out" either. It is restyled in another pull
  request of today, so it was left alone here.
- Still open under #70: further methods if you want them (say which in the
  issue), and S7.
- Tests: none added. The change is one button and a call to Supabase; there
  is no decision in it that could be tested without the network.
- Verified: build and unit tests in CI. Nobody has seen this on a screen
  yet. Trial merge with #98, which edits the same file further up: no
  conflict.
- Human check on a device:
  - Sign in with a method or address you have not used before: "Your
    Profile" appears with "Not the account you meant? Sign out" under the
    button. A tap brings back the login screen; signing in the usual way
    opens your real account with its lobbies.
  - "Edit Profile", opened from the hub: the line is not there.
  - A brand-new user can still fill in the profile and "Save Profile" as
    before.
- Backlog: nothing to tick; the work is tracked in issue #70.
