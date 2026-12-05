# 2026-12-05: U16, VoiceOver says what the quick-add buttons do

- Backlog item U16. The four buttons at the top of the lobby screen and on
  the Lock Screen are only an emoji. VoiceOver read the emoji's own name
  ("beer mug", "tumbler glass", "droplet"), with no word that a tap adds a
  drink at once, or how much.
- `QuickAddDrinkPreset` (shared by the app and the widget) has two new
  properties: `accessibilityLabel`, for example "Add Beer, 330
  millilitres, 5 percent" ("Add Water, 250 millilitres" without a
  percent), and `emoji`, the picture on the button.
- Lobby screen (`LobbyView`): the four buttons are now drawn from
  `QuickAddDrinkPreset.defaults` instead of four copies with the names and
  numbers written out again, and each has its label. Same pictures, same
  order, same amounts.
- Lock Screen and Dynamic Island (`BeerPartyWidgetLiveActivity`): each
  button has its label; the "Custom" button is read with the custom
  drink's own name and amounts ("Add Gin Tonic, 200 millilitres, 12.5
  percent").
- Nothing looks different and nothing else changed for people who do not
  use VoiceOver.
- Tests: `QuickAddAccessibilityTests`, nine tests: the four labels, a
  custom drink, whole numbers without ".0", the singular, the pictures,
  and that the four drinks kept their amounts.
- Other open pull requests on `LobbyView.swift`: #110 (line 1440) and
  #111 (lines 922 and 1096); this one changes lines 492 to 510 and 676 to
  685. Checked with trial merges: no conflict.
- Verified: build and unit tests in CI. Nobody has listened to it with
  VoiceOver; CI cannot.
- Human check on a device (Settings, Accessibility, VoiceOver, or ask
  Siri "turn on VoiceOver"):
  - Lobby screen: touch each of the four emoji buttons. You hear "Add
    Beer, 330 millilitres, 5 percent, button" and so on; water without a
    percent. A double tap adds the drink as before.
  - Lock Screen with quick add on: the same for its buttons, and
    "Custom" is read with your custom drink's name.
  - Without VoiceOver: the four buttons look and work as before, and
    each adds the same drink as before (beer 330 ml 5 %, wine 150 ml
    12 %, shot 44 ml 40 %, water 250 ml).
- Backlog: U16 ticked.
