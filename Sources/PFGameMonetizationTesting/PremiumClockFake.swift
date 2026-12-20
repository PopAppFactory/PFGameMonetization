// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

#if DEBUG
import Combine
import Foundation

/// A clock whose time moves only when the test calls `advance(by:)`.
public final class PremiumClockFake: PremiumClock {

  /// The clock's time, for the model's `now`.
  public private(set) var now: Date

  public init(now: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
    self.now = now
  }

  /// The actions waiting to run.
  public var scheduledCount: Int { scheduled.count }

  public func schedule(after interval: TimeInterval, _ action: @escaping () -> Void) -> AnyCancellable {
    let id = nextID
    nextID += 1
    scheduled.append(Entry(id: id, due: now.addingTimeInterval(max(0, interval)), action: action))
    return AnyCancellable { [weak self] in
      self?.scheduled.removeAll { $0.id == id }
    }
  }

  /// Moves the time on, running each action that falls due, in order, at its own time.
  public func advance(by interval: TimeInterval) {
    let end = now.addingTimeInterval(interval)
    while let next = scheduled.filter({ $0.due <= end }).min(by: { ($0.due, $0.id) < ($1.due, $1.id) }) {
      scheduled.removeAll { $0.id == next.id }
      now = max(now, next.due)
      next.action()
    }
    now = end
  }

  // MARK: - Private

  private struct Entry {
    let id: Int
    let due: Date
    let action: () -> Void
  }

  private var scheduled: [Entry] = []
  private var nextID = 0
}
#endif
