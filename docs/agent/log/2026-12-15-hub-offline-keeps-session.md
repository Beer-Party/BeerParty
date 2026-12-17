# 2026-12-15: B39, the hub without a connection no longer says "sign in again"

- The bug (found by reading, not reproduced): the hub asks for the
  session every time it appears and on pull-to-refresh. With a sign-in
  more than an hour old that means renewing it over the network, which
  fails without a connection. The hub took that as "not signed in": it
  emptied "Your Lobbies", removed the photo, hid "Sign Out" and "Edit
  Profile" and wrote "Could not load session. Please sign in again." on
  a screen with nowhere to sign in. The user was signed in all along.
- Now a failed session request keeps the hub as it is:
  - the user comes from `authVM.userId` (what the app knows as signed
    in), so "Sign Out" and "Edit Profile" stay;
  - the list, the photo and the address stay, as long as they belong to
    that user;
  - the line under the list says "Couldn't load your lobbies." with the
    usual advice (`UserFacingError`: "You seem to be offline. Check
    your connection and try again."). It is the same line a failed
    lobby request uses, so it goes away with the next reload that
    works, and "no lobbies yet" is not shown next to it.
- "What the hub keeps" is one function, `HubFailedLoad.kept`. When
  nobody is signed in it keeps nothing; `AuthViewModel` shows the login
  screen in that case, as before.
- Not changed: `AuthViewModel.loadInitialSession` still treats a
  session that cannot be renewed at app start as "signed out" for a
  moment (noted in the log of 2026-12-13). That is the app's start, not
  the hub, and wants its own look.
- Tests: `HubFailedLoadTests` (four): the same user keeps everything;
  the first load takes the user from the sign-in; another user's rows
  do not stay; signed out keeps nothing.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - With a connection: the hub loads as before; pull down reloads.
  - Use the app, wait more than an hour, switch on flight mode, bring
    the app to the front and pull down on the hub: the lobbies, the
    photo and "Sign Out" are still there, and the line under the list
    says "Couldn't load your lobbies. ..." Flight mode off, pull down:
    the line goes away.
  - "Sign Out" still leads to the login screen.
- Backlog: B39 ticked.
