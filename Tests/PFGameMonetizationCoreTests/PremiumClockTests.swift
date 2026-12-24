// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineSchedulers
import PFGameMonetizationCore
import PFGameMonetizationCoreTesting
import XCTest

final class PremiumClockTests: XCTestCase {

  func testSchedulerClockRunsTheActionOnTimeOnce() {
    let scheduler = DispatchQueue.test
    let clock = SchedulerPremiumClock(scheduler: scheduler.eraseToAnyScheduler())
    var runs = 0
    let timer = clock.schedule(after: 2) { runs += 1 }
    scheduler.advance(by: .milliseconds(1999))
    XCTAssertEqual(runs, 0)
    scheduler.advance(by: .milliseconds(1))
    XCTAssertEqual(runs, 1)
    scheduler.advance(by: .seconds(10))
    XCTAssertEqual(runs, 1)
    timer.cancel()
  }

  func testSchedulerClockDropsACancelledAction() {
    let scheduler = DispatchQueue.test
    let clock = SchedulerPremiumClock(scheduler: scheduler.eraseToAnyScheduler())
    var runs = 0
    clock.schedule(after: 1) { runs += 1 }.cancel()
    scheduler.advance(by: .seconds(2))
    XCTAssertEqual(runs, 0)
  }

  func testFakeClockRunsDueActionsInOrderAtTheirTimes() {
    let clock = PremiumClockFake()
    let start = clock.now
    var log: [(String, TimeInterval)] = []
    let timers = [
      clock.schedule(after: 3) { log.append(("b", clock.now.timeIntervalSince(start))) },
      clock.schedule(after: 1) { log.append(("a", clock.now.timeIntervalSince(start))) },
      clock.schedule(after: 9) { log.append(("c", clock.now.timeIntervalSince(start))) },
    ]
    clock.advance(by: 5)
    XCTAssertEqual(log.map(\.0), ["a", "b"])
    XCTAssertEqual(log.map(\.1), [1, 3])
    XCTAssertEqual(clock.now.timeIntervalSince(start), 5)
    XCTAssertEqual(clock.scheduledCount, 1)
    timers[2].cancel()
    XCTAssertEqual(clock.scheduledCount, 0)
  }
}
