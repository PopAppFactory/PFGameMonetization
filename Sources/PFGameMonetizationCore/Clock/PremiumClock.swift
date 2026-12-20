// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineSchedulers
import Foundation

/// Runs the package's delays: the end of the free week, the wait's limit, and the pause before a
/// card closes. An app that pauses its own time adapts its clock to it.
public protocol PremiumClock: AnyObject {
  /// Runs `action` once, `interval` seconds from now, unless the returned value is cancelled or
  /// released first.
  func schedule(after interval: TimeInterval, _ action: @escaping () -> Void) -> AnyCancellable
}

/// A clock on a dispatch scheduler: `.main` in an app, a test scheduler in a test.
public final class SchedulerPremiumClock: PremiumClock {

  public init(scheduler: AnySchedulerOf<DispatchQueue> = .main) {
    self.scheduler = scheduler
  }

  public func schedule(after interval: TimeInterval, _ action: @escaping () -> Void) -> AnyCancellable {
    Just(())
      .delay(for: .seconds(max(0, interval)), scheduler: scheduler)
      .sink { action() }
  }

  private let scheduler: AnySchedulerOf<DispatchQueue>
}
