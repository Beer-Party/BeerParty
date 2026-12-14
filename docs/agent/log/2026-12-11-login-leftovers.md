# 2026-12-11: Q14, two leftovers in the login screen

- The slideshow pull request (#130) is merged, so the two things left
  out on 2026-12-10 could be done:
  1. `readableAuthError` is gone. Its one special case was the
     developer's note "check callback URL config in Supabase and
     Google" for a cancelled Google sign-in. Since U17 a cancelled
     sign-in shows no message at all and never reached it. The Google
     failure line now calls `UserFacingError.message(couldNot:error:)`
     itself, as the Apple lines next to it do. The words a user sees
     after a real failure are the same as before.
  2. The thin white rim around the mug orb at the top of the login
     screen is gone (one `strokeBorder`). It was the last outline from
     issue #128's list. The orb keeps its gradient, gloss and glow.
- No behaviour changes, no logic added, so no new test. The existing
  `GoogleSignInTests` still cover "cancelled or failed".
- Noticed, not changed: the small camera badge on the profile picture
  (`ProfileSetupView`) still has a thin white rim. It sits on a photo,
  where the rim is what separates it from the picture, so it was left
  with the photo rings that #131 kept on purpose.
- Verified: build and unit tests in CI. Not seen on a screen.
- Human check on a device:
  - Login screen: the mug orb still stands out from the background
    without its rim.
  - "Continue with Google", then close the sheet: no message. (A real
    failure is hard to produce by hand.)
- Backlog: Q14 ticked.
