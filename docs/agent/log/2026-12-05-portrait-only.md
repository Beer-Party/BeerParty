# 2026-12-05: U15, an iPhone no longer turns the app sideways

- Backlog item U15. The project allowed both sideways directions on
  iPhone, and no screen is laid out for that: on the lobby screen the four
  emoji buttons pinned to the top cover about a third of a sideways
  screen, and with the keyboard open nothing of the form can be seen.
- One build setting changed, in both configurations (Debug and Release) of
  the app target in `project.pbxproj`:
  `INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone` is now only
  `UIInterfaceOrientationPortrait`. The iPad line is unchanged (Apple
  expects an iPad app to turn).
- Nothing else in the project file changed: no signing, team, bundle id,
  entitlement or deployment target.
- Tests: `InterfaceOrientationTests`, two tests that read the Info.plist
  of the built app: an iPhone gets portrait only, an iPad may still turn.
  They fail if a sideways direction is ticked again in Xcode.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a device:
  - Rotation lock off, turn the phone sideways on the login screen, the
    hub and the lobby screen: nothing rotates.
  - The map, the photo picker and the share sheet still open upright.
- Backlog: U15 ticked (only the tick on its first line, so that this pull
  request and the one for U16, the next item, do not collide).
