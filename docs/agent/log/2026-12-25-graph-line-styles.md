# 2026-12-25: U24, lines that share a colour get another stroke

- Before: the graph's palette has eight colours, and Swift Charts starts
  again at the first when there are more lines. In a lobby of nine the
  ninth member's line was aqua like the first one's; where the two
  crossed, which went on as which could not be seen.
- Now: the first eight lines are drawn as before, the ninth to
  sixteenth dashed, the seventeenth to twenty-fourth dotted. From the
  twenty-fifth on the strokes start again (solid); with three strokes
  and eight colours that is as far as it goes.
- Which line is "the nth": the members who have a point, ordered by
  user id. So every phone in the lobby draws the same member in the
  same colour and stroke. Before, the order came from the order of the
  points, so this can give a member another colour than yesterday; the
  colours themselves are the same eight.
- How: `BACLineStyles.style(forLineAt:colorCount:)` (colour index and
  stroke) and `BACLineStyles.lines(for:colorCount:)` (one `BACLine` per
  member). `BACGraphSection` hands the chart the names and colours in
  that order (`chartForegroundStyleScale(domain:range:)`) and sets
  `lineStyle` per line. The point and the name at the end of a line
  keep the colour, as does the legend.
- The lines are worked out from all points of the evening, not from
  the visible window, so "2h / 5h / All" and pinching change no
  colour.
- Fourteen new tests in `BACLineStylesTests`.
- Verified: build and unit tests in CI. How the dashed and dotted
  strokes look was not seen: there is no phone here, and it needs nine
  accounts.
- Human check:
  - A lobby of up to eight: the graph looks as before (lines solid,
    eight different colours); a member's colour may differ from the
    one they had, and is the same on every phone.
  - If nine accounts can be had: the ninth line is dashed and can be
    told from the solid one of the same colour. The lengths of the
    dashes are in `BACLineStyle.Stroke.dash` if they should be finer
    or coarser.
  - The legend under the graph still names every member.
- Backlog: U24 ticked.
