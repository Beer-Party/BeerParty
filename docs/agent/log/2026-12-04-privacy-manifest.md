# 2026-12-04: S13, privacy manifests for the app and the widget

- Backlog item S13. Apple asks every app, and each extension inside it, for
  a file `PrivacyInfo.xcprivacy`. Without it an upload to App Store Connect
  is answered with a warning mail (ITMS-91053) and can be refused.
- New `BeerParty/PrivacyInfo.xcprivacy` (the app) and
  `BeerPartyWidget/PrivacyInfo.xcprivacy` (the Lock Screen widget). Both
  folders are synchronised with their targets, so the project file did not
  have to change.
- Both say: no tracking, no tracking domains.
- "Required reason" functions. The only one either target uses is
  `UserDefaults` (checked by searching the code for the others on Apple's
  list: file timestamps, system boot time, disk space, active keyboards;
  none is used):
  - app: `CA92.1` (its own settings: the remembered nickname) and `1C8F.1`
    (the app group shared with the widget);
  - widget: `1C8F.1`.
- Data the app collects, in the app's file. Each is marked as linked to the
  user, not used for tracking, and used for app functionality only:

  | In the file | What it is in BeerParty |
  |---|---|
  | Email address | the sign-in address |
  | User ID | the account id |
  | Precise location | live location while sharing is on |
  | Photos or videos | the profile photo |
  | Health | body weight, and the drinks and BAC worked out from them |
  | Other user content | nickname, lobby name, drink names, motions |
  | Other data types | age and gender |

  The backlog item named the first four and weight, age and gender. Apple
  has no category for age or gender, hence "other data types"; "other user
  content" was added because nicknames and drink names are typed by the
  user and stored. Choosing "Health" for weight and drinks is a judgement:
  it is the cautious reading.
- The widget's file lists no collected data of its own: what the Lock
  Screen buttons send (a drink, a vote) is covered by the app's list.
- The libraries (Supabase, Google Sign-In) bring their own manifests.
- Tests: `PrivacyManifestTests` reads the file out of the built app: it is
  there, says "no tracking", declares `UserDefaults` with both reasons,
  lists precise location, and every kind is linked, not for tracking and
  for app functionality only. This also fails if the file ever stops being
  copied into the app.
- Verified: both files parse as property lists (checked here); build and
  unit tests in CI. CI cannot show what App Store Connect makes of them.
- Human must do, before the first upload:
  - In App Store Connect, "App Privacy": the answers there must name the
    same kinds of data as the table above. If you would answer differently
    (for example not "Health"), change the file to match, or say so in an
    issue.
  - In Xcode: Product, Archive, then right-click the archive, "Generate
    Privacy Report". The PDF should show BeerParty and BeerPartyWidget
    with the entries above.
- Backlog: S13 ticked.
