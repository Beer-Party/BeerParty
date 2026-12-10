# 2026-12-10: U17, closing the Google sign-in sheet is no longer a failure

- Backlog item U17. A user who tapped "Continue with Google" and then
  closed the web sheet was told "Google sign-in failed: Authentication
  was canceled. If this happened automatically, check callback URL
  config in Supabase and Google." That is a note for a developer, and
  the user has not failed at anything.
- Now a closed sheet leaves the screen as it was, with no message, the
  same as Apple's button next to it. The check is
  `GoogleSignIn.isCancellation` (new file, no UI): the web sheet's
  "cancelled" error, or a cancelled task. Everything else is still
  shown as "Google sign-in failed: ...".
- `LoginView.signInWithGoogle` asks that function before it writes a
  message. Five lines changed in `LoginView.swift`.
- Left on purpose: `LoginView.readableAuthError` still contains the
  developer's note. It can no longer be reached, but the lines right
  above it are deleted by the open pull request #130 (the slideshow),
  and a change next to them would make the two pull requests collide.
  Remove the three lines once #130 is merged (noted in today's backlog
  pull request).
- If the callback address in Supabase or Google is ever set up wrongly,
  the sheet closes by itself and the app now says nothing. That is the
  case the old note was for. It concerns the owners, not users; the
  sign-in simply does not happen, and the Supabase auth log shows why.
- New tests in `GoogleSignInTests`: closing the sheet and a cancelled
  task are no failure; the sheet's other errors, a lost connection and
  Apple's own "cancelled" are.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device (signed out):
  - Tap "Continue with Google", then "Cancel" on the system's question
    or close the web sheet: back on the login screen with no red or
    grey message.
  - Tap it again and sign in: it works as before.
  - In flight mode, tap it: a message still appears ("Google sign-in
    failed: ...").
- Backlog: U17 ticked.
