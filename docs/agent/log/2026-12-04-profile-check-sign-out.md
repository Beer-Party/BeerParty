# 2026-12-04: issue #70, "Sign out" on the "Couldn't load your profile" screen

- Asked for in issue #70 by an owner. The logs of 2026-12-02 left two things
  for a later run, and both pull requests they waited for are merged now.
- `ProfileCheckFailedView` (the glass pane with "Try again"): a quiet "Sign
  out" under the button. Until now the only way off this screen was a
  profile check that works; someone on the wrong account, or whose check
  keeps failing, could not get back to the login screen.
- One sign-out for the whole app: the hub (`PreLobbyView`) now calls
  `AuthViewModel.signOut()` instead of repeating the same three steps. The
  hub still asks "Sign out?" first and still shows a line when it fails.
- `AuthViewModel.signOut()` now reads the session again when the sign-out
  request fails as well. This screen is mostly seen without a connection,
  and the request to the server then fails; if the session on the phone is
  already gone at that point, the login screen now appears, and if it is
  not, the screen stays as it is.
- No question is asked first on this screen: there is nothing to lose.
- No new dependency, no database change.
- Tests: none added. Two buttons and a call to Supabase; there is no
  decision in it that could be tested without the network.
- Verified: build and unit tests in CI. Nobody has seen this on a screen.
- Not known from here: whether "Sign out" without a connection really ends
  the session on the phone, or leaves the user on the same screen. That
  depends on the Supabase library and needs the device check below.
- Human check on a device:
  - Close the app, flight mode on, open the app: the pane shows "Try again"
    and under it "Sign out". Tap "Sign out": the login screen should
    appear. If nothing happens, say so in issue #70.
  - With a connection, on the hub: "Sign Out" still asks first and then
    brings back the login screen. If Lock Screen buttons were on, they are
    gone afterwards.
- Still open under #70: further sign-in methods if you want them (say which
  in the issue), and deleting an account (S7, needs your decision).
- Backlog: nothing to tick; the work is tracked in issue #70.
