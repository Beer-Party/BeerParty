import Foundation

/// The motions of a lobby as the lobby screen holds them: the list last
/// read from the server, whether it is being read again, and which motion
/// a vote is being sent for. No UI, no network: the lobby screen sends the
/// requests and reports back.
struct LobbyMotionList {
  /// Every motion of the lobby, as last read.
  private(set) var all: [LobbyMotion] = []
  /// True while the list is being read again.
  private(set) var isRefreshing = false
  /// The motion whose vote is on its way, if any: its two buttons are off.
  private(set) var voteInFlightID: UUID?

  /// The motion that is open for voting. The database should hold one at
  /// most; of several, the newest.
  var active: LobbyMotion? {
    all
      .filter { $0.isActive }
      .sorted { $0.createdAt > $1.createdAt }
      .first
  }

  /// The motions that are decided, in the order they were read.
  var past: [LobbyMotion] {
    all.filter { !$0.isActive }
  }

  /// Where a motion leads, for the "Motion time" announcement. Nil for a
  /// motion that is not in the list.
  func targetText(of motionID: UUID) -> String? {
    all.first { $0.id == motionID }?.targetText
  }

  /// The list was read from the server.
  mutating func replace(with fetched: [LobbyMotion]) {
    all = fetched
  }

  /// Asks to read the list again. False when a read is already running,
  /// unless `force` is set (after the user's own motion or vote, which the
  /// running read may have missed). After true, call `finishRefresh` when
  /// the read is over, whether it worked or not.
  mutating func beginRefresh(force: Bool = false) -> Bool {
    guard !isRefreshing || force else { return false }
    isRefreshing = true
    return true
  }

  mutating func finishRefresh() {
    isRefreshing = false
  }

  /// A tap on "Aye" or "Neigh" for this motion; call `finishVote` when the
  /// request and the reload after it are over.
  mutating func beginVote(on motionID: UUID) {
    voteInFlightID = motionID
  }

  mutating func finishVote() {
    voteInFlightID = nil
  }

  /// The decided motions among `motions` that passed, whose time has come
  /// and that nobody has announced yet (`MotionTally.shouldAnnounceArrival`),
  /// in the order given. Empty nearly every time.
  static func dueForAnnouncement(in motions: [LobbyMotion], now: Date) -> [LobbyMotion] {
    motions.filter { motion in
      !motion.isActive && MotionTally.shouldAnnounceArrival(
        passed: motion.passed,
        targetAt: motion.targetAt,
        notifiedAt: motion.notifiedAt,
        now: now
      )
    }
  }
}
