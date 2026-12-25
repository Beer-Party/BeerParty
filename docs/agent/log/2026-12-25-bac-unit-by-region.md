# 2026-12-25: U22, the BAC is written in the unit of the phone's region

- Before: "0.80‰" everywhere, and "per mille" for VoiceOver. In the
  United States, Canada, the United Kingdom, Australia and New Zealand
  the same value is written "0.080%" and the limit people know is
  "0.08"; a user there reads "0.80" as ten times what it is.
- Now: a phone whose region is one of those five shows a percentage
  with three decimals ("0.080%"), every other phone per mille as
  before. The region is the one set in the Settings app
  (`Locale.current.region`), as for the weight (U11).
- How: `BACUnit` (`perMille`, `percent`) with `forRegion`, `text`,
  `preciseText` (the point under the finger, one more decimal),
  `spokenText` and `value`. Used in `LiveBACSection` (value and
  VoiceOver), `BuddySection` and `BuddyComparisonData.spokenSummary(in:)`,
  and `BACGraphSection` (the point under the finger and the numbers on
  the left axis).
- Unchanged: the value itself, what is stored and uploaded
  (`bac_estimate`), the bars of the "Live BAC" list, the graph's scale.
  The headline of the buddy comparison holds no number.
- Decisions made here:
  - Spoken percent has three decimals ("0.080 percent"), not two as in
    the backlog's example, so that it says what the screen shows
    ("0.085" would otherwise be said as "0.09").
  - The numbers on the graph's axis are written by the system's number
    format, as before (a comma where the phone's language uses one),
    with at most three decimals.
  - Two phones in one lobby can show different units (a visitor from
    the US next to a German phone). Each owner reads their own unit;
    the sign is always shown.
- Thirteen new tests in `BACUnitTests`; the test of the spoken buddy
  summary now covers both units.
- `BACGraphSection.swift` is also changed by today's branch
  `agent/2026-12-25-graph-line-styles` (U24), in other lines; the two
  were merged together in a scratch copy without conflict.
- Verified: build and unit tests in CI. Not tried on a phone.
- Human check on a phone:
  - Region Germany (Settings > General > Language & Region): the
    lobby looks as before, "0.80‰".
  - Region United States: "Live BAC" shows "0.080%", the buddy
    difference too, the graph's axis counts in hundredths (0.05, 0.1),
    and a long press on the graph shows four decimals.
  - VoiceOver on a "Live BAC" line says "percent" there.
- Owners: if you would rather have one unit for everybody, or a
  switch in the profile, say so in an `agent-queue` issue; the unit is
  decided in one place (`BACUnit.current`).
- Backlog: U22 ticked.
