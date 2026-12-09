import SwiftUI

/// The "Active Motion" section of the lobby screen: the motion that is open
/// for voting, its count so far, and the "Aye" and "Neigh" buttons (or "You
/// already voted."). It only shows them; the lobby screen sends the vote and
/// keeps the motion up to date.
struct ActiveMotionSection: View {
  let motion: LobbyMotion
  /// nil while the lobby screen does not know yet who is signed in.
  let currentUserID: UUID?
  /// The motion a vote is being sent for; nil when none is on its way.
  let voteInFlightID: UUID?
  let onVote: (MotionVoteChoice) -> Void

  /// True once the current user's vote is among the motion's votes.
  private var hasVoted: Bool {
    guard let currentUserID else { return false }
    return motion.votes.contains(where: { $0.userId == currentUserID })
  }

  var body: some View {
    Section("Active Motion") {
      VStack(alignment: .leading, spacing: 10) {
        Text("Motion towards \(motion.targetText) in \(motion.delayMinutes) min")
          .font(.headline)
        Text("Proposed by \(motion.proposerNickname)")
          .font(.footnote)
          .foregroundStyle(.secondary)
        // Looks at the clock once a second: the voting time ends between two
        // of the lobby screen's refreshes (they are 30 seconds apart), and the
        // database refuses a vote from that moment on.
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
          let timeIsUp = MotionVotingState.isTimeUp(closesAt: motion.votingClosesAt, now: timeline.date)

          VStack(alignment: .leading, spacing: 10) {
            if timeIsUp {
              Text(MotionVotingState.countingMessage)
                .font(.footnote)
                .foregroundStyle(.secondary)
            } else {
              Text("Voting closes \(motion.votingClosesAt, style: .relative) or when all members vote.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            Text("Aye: \(motion.ayeCount) • Neigh: \(motion.neighCount)")
              .font(.footnote.monospacedDigit())
              .foregroundStyle(.secondary)

            if hasVoted {
              Text("You already voted.")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(AeroTheme.leaf)
            } else {
              HStack(spacing: 12) {
                Button(voteInFlightID == motion.id ? "Voting..." : "Aye 🏴‍☠️") {
                  onVote(.aye)
                }
                .buttonStyle(AeroGlossButtonStyle())
                .disabled(voteInFlightID != nil || timeIsUp)

                Button(voteInFlightID == motion.id ? "Voting..." : "Neigh 🐴") {
                  onVote(.neigh)
                }
                .buttonStyle(LiquidGlassButtonStyle())
                .disabled(voteInFlightID != nil || timeIsUp)
              }
            }
          }
        }
      }
      .padding(.vertical, 4)
    }
  }
}
