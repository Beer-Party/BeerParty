# 2026-12-17: B40, app part: a refused second motion says so

- Before: when the database refuses a motion because the lobby has one
  open already (the unique index of
  `20261216100000_one_open_motion_per_lobby.sql`), the proposer read
  "Couldn't create the motion. Please try again." and saw the other
  member's motion up to 30 seconds later.
- Now: `createMotion` in `LobbyView` asks `MotionProposal.failure`
  what the failure means. A unique violation
  (`DatabaseError.isUniqueViolation`, from B38) is answered with
  "There is already an active motion.", the same words as the phone's
  own check, and the motions are read again at once, so the other
  proposal is under "Active Motion" right away. What was typed stays
  in the field. Every other failure is said as before.
- The only unique rule a new motion can break is that index (the
  table's other one is its generated id), so the code does not look
  at the rule's name.
- Until an owner has applied the migration the database refuses
  nothing, and nothing changes.
- Four new tests in `MotionProposalTests`: a refusal as second motion
  gives the sentence; it is the sentence of the phone's own check;
  another failure is not taken for it; the words stay in the field.
- `LobbyView.swift`: only the `catch` of `createMotion` changes.
  No pull request is open.
- Verified: build and unit tests in CI. Not tried on a phone; the
  refusal itself needs the migration and two phones.
- Human check, after the migration is applied, on two phones in one
  lobby:
  - Both type a destination and tap "Create Motion" at the same
    moment. One reads "Motion opened for voting."; the other reads
    "There is already an active motion.", sees the first one's
    motion under "Active Motion" at once and still has its own words
    in the field.
  - Without a connection, "Create Motion" still says "Couldn't create
    the motion. You seem to be offline. ...".
- Backlog: B40 ticked. Its migration stays in section 0 for an owner.
