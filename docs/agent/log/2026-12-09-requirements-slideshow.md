# 2026-12-09: issue #128, the green switches on the first screen become a three-page slideshow

- Asked for in issue #128 by an owner: remove the green Apple switches
  from the first screen, "maybe include a lime scooters inspired 3
  screen slideshow of the requirements with stylish graphics". Read as:
  the four toggles on the login screen ("I am at least 18" and the
  three promises), which were the only green system switches in the
  app.
- The login screen now has, in place of the pane with four switches,
  one glossy button: "I'm 18 or older. Get started". Under it: "Three
  short promises first, then you sign in." and the line about medical
  accuracy.
- The button opens a full-screen slideshow, `RequirementsTourView`:
  three pages, one promise each ("Don't drink and drive", "Know your
  limit", "Look after your crew"), with the sentence of the promise
  word for word as it was on the switch. Each page has a picture made
  of light: a glossy orb with a symbol, a halo in the page's colour
  (aqua, amber, violet) and three small symbols around it. No lines or
  borders. Swipe or tap "I promise"; a long dot shows the page.
- After the third promise the slideshow closes and the three sign-in
  buttons appear, under "Promises made. Choose how to sign in."
- A swipe cannot skip a promise: `RequirementsTour` (plain value, no
  UI) keeps count, and a tap on a later page leads back to the first
  page still open. The "x" at the top closes the slideshow without
  accepting. Four tests in `RequirementsTourTests`.
- Decisions made here, for the owners to overrule:
  - The age question is the wording of the first button, not a page of
    its own, so the slideshow has the three screens asked for.
  - As before, the acceptance is kept only while the app runs (U14,
    `needs-owner`, is still open): after signing out the button and
    the slideshow come again. With three taps this is quicker than the
    four switches were. U14's text still says "four confirmations".
- Not part of this: the other points of #128 (borders, a more modern
  look everywhere); see today's other pull request for the borders.
- Verified: build and unit tests in CI. This workspace cannot run the
  app, so nobody has seen the slideshow on a screen yet. Please look
  before merging.
- Human check on a device (signed out):
  - First screen: no switches; the button "I'm 18 or older. Get
    started"; no sign-in buttons yet.
  - Tap it: three pages, each with its picture, title and promise. The
    pictures look right (symbols present, nothing cut off) on a small
    phone as well.
  - Swipe to page 3 and tap "I promise": it goes back to page 1.
  - After the third promise: back on the first screen, with Apple,
    Google and email sign-in. Each still works.
  - "x" on the slideshow: back on the first screen, still without
    sign-in buttons.
  - VoiceOver reads the title and promise of each page and "Page 1 of
    3".
- Backlog: nothing to tick; the work is tracked in issue #128.
