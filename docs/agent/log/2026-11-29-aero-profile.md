# 2026-11-29: issue #71, the profile screen in the Aero look

- Asked for in issue #71 by an owner. The hub was the first step (#77,
  merged), the lobby screen is the second (#79, open). This is the profile
  screen: "Your Profile" for a new user and "Edit Profile" from the hub.
  It was still the plain grey system form.
- Only `ProfileSetupView.swift` changes, and only how it looks:
  - The Aero background behind the form, and the rounded typeface, as on
    the hub.
  - The picture stands free at the top, larger (104 points), with a ring
    of aqua running into blue, a soft glow and a small camera badge. Under
    it one line in aqua: "Tap to add a picture", or "Tap the picture to
    change it" when there is one.
  - "Profile" and "Location Sharing" are glass panes with quiet lines
    between the rows.
  - "Save Profile" is the glossy main button, on its own below the panes;
    greyed while the form is incomplete, as before.
- Two small additions to the words, say so if you want them gone:
  - For a new user, one line at the top: "A few details so that your blood
    alcohol estimate fits you."
  - Under the "Profile" pane: "Your weight, age and gender are used to
    estimate your blood alcohol level." It says what the values are for and
    promises nothing about who can see them (see S6).
- The picture's button is now explicitly a plain button, so that the
  app-wide glass button style cannot draw a pane around it.
- The glass behind the rows is a few lines at the bottom of this file. The
  lobby pull request (#79) adds the same thing to the theme as
  `aeroRows()`; `AppVisualTheme.swift` is not touched here so the two
  cannot collide. Once both are merged, a later run can make this screen
  use `aeroRows()`.
- No logic changed (fields, limits, saving, photo upload are as they
  were), so no new unit tests.
- Not touched, for later runs under #71: login (waits for #78, which adds
  a button there), the "Join Lobby" and "Make Lobby" sheets (wait for
  #82), the Lock Screen widget.
- Verified: build and unit tests in CI. This workspace cannot run the app,
  so nobody has seen this on a screen yet. Please look before merging.
- Human check on a device:
  - New account: the profile screen shows the background, the picture
    placeholder with ring and camera badge, two glass panes and the glossy
    button; text in the fields and the red limit lines (try weight 750) are
    readable on the glass.
  - Tap the picture: the photo picker opens; only the picture is
    tappable, not the whole row. The chosen photo fills the circle.
  - "Edit Profile" from the hub (it opens as a sheet): same look, values
    filled in, "Save Profile" saves and closes.
  - The weight unit switch and the "Gender" menu are readable and work.
  - Smallest phone you have, and large text (Settings, Accessibility):
    nothing is cut off; the form scrolls.
  - With "Reduce Transparency" on, the panes are still readable.
- Backlog: nothing to tick; the work is tracked in issue #71.
