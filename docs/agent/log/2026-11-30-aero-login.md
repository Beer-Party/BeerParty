# 2026-11-30: issue #71, the login screen in the Aero look

- Asked for in issue #71 by an owner. Hub (#77), lobby (#79) and profile
  (#89) are merged; the login screen was the last full screen in the old
  look: an orange and yellow gradient, with text that the app's dark mode
  turned white on yellow in places.
- Only `LoginView.swift` changes, and only how it looks:
  - The Aero background, and the rounded typeface, as on the other screens.
    The pulsing white circle is gone (the theme's rule: nothing moves).
  - At the top a glossy aqua emblem with a mug, the title and the tagline,
    centred.
  - The three features and the confirmations are glass panes. The feature
    icons are aqua; the switches are green when on.
  - "Continue with Apple" is Apple's own white button as before. "Continue
    with Google" is a glass button with white text, dimmed while it cannot
    be used. "Continue with email" is an aqua text line.
  - The screen scrolls now, so nothing is cut off on a small phone or with
    large text.
- Three small things besides colour, say so if you want them otherwise:
  - While the four switches are not all on, one line under the buttons says
    "Switch on the four confirmations above to sign in." Before, the
    buttons were just grey with no reason given.
  - The navigation bar with the small title "Login" is hidden; the screen
    has its own title.
  - The body of the view is split into `header`, `confirmations` and
    `signInButtons` so it stays readable. The sign-in code below it is
    untouched.
- No logic changed (the same four confirmations, the same three sign-in
  paths), so no new unit tests.
- Still open under #71 for later runs: the "Join Lobby" and "Make Lobby"
  sheets and the Lock Screen activity (both have pull requests from today),
  then the lobby's "Create Motion" button, text fields and "Edit Drink"
  sheet, and `ProfileSetupView` using the shared `aeroRows()`.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device (sign out first):
  - The screen shows the blue background, the emblem, two glass panes and
    the three sign-in choices; all text is readable.
  - With the switches off: the three choices look dimmed and do nothing,
    and the hint line is shown. Switch 1 on: switches 2 to 4 become usable.
    All four on: the hint goes away.
  - "Continue with Apple", "Continue with Google" and "Continue with
    email" each still sign in.
  - Smallest phone you have, and large text (Settings, Accessibility): the
    screen scrolls and every button can be reached.
  - Cancel a Google sign-in: the message under the buttons is readable.
- Backlog: nothing to tick; the work is tracked in issue #71.
