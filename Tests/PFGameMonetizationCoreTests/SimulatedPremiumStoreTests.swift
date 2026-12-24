// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import CombineSchedulers
import PFGameMonetizationCore
import XCTest

final class SimulatedPremiumStoreTests: XCTestCase {

  func testItOwnsNothingAndAnswersAtOnce() {
    let store = SimulatedPremiumStore(scheduler: .immediate, locale: Locale(identifier: "en_US"))
    var ownership: [PremiumOwnership?] = []
    var records: [DownloadRecord] = []
    var prices: [PremiumPrices?] = []
    let subscriptions = [
      store.ownership.sink { ownership.append($0) },
      store.record.sink { records.append($0) },
      store.prices.sink { prices.append($0) },
    ]

    XCTAssertEqual(ownership, [.nothing])
    XCTAssertEqual(records, [.notEarlierBuyer])
    XCTAssertEqual(prices, [PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true)])
    subscriptions.forEach { $0.cancel() }
  }

  func testItShowsItsPricesInTheDevicesLocale() {
    let store = SimulatedPremiumStore(scheduler: .immediate, locale: Locale(identifier: "de_DE"))
    var prices: PremiumPrices?
    let subscription = store.prices.sink { prices = $0 }
    XCTAssertEqual(prices?.monthly?.contains("1,99"), true)
    subscription.cancel()
  }

  func testAPurchaseLandsHalfASecondLaterAndOwnsItsPlan() {
    for (plan, owned) in [(PremiumPlan.monthly, PremiumOwnership.subscribed), (.lifetime, .lifetime)] {
      let scheduler = DispatchQueue.test
      let store = SimulatedPremiumStore(scheduler: scheduler.eraseToAnyScheduler())
      var outcomes: [PurchaseOutcome] = []
      var ownership: [PremiumOwnership?] = []
      let subscriptions = [
        store.ownership.sink { ownership.append($0) },
        store.purchase(plan).sink { outcomes.append($0) },
      ]

      scheduler.advance(by: .milliseconds(499))
      XCTAssertEqual(outcomes, [], "\(plan)")
      scheduler.advance(by: .milliseconds(1))
      XCTAssertEqual(outcomes, [.purchased], "\(plan)")
      XCTAssertEqual(ownership, [.nothing, owned], "\(plan)")
      subscriptions.forEach { $0.cancel() }
    }
  }

  func testAPurchaseThatDoesNotLandOwnsNothing() {
    for outcome in [PurchaseOutcome.pending, .cancelled, .failed] {
      let store = SimulatedPremiumStore(answers: .init(outcome: outcome), scheduler: .immediate)
      var outcomes: [PurchaseOutcome] = []
      var ownership: [PremiumOwnership?] = []
      let subscriptions = [
        store.ownership.sink { ownership.append($0) },
        store.purchase(.monthly).sink { outcomes.append($0) },
      ]
      XCTAssertEqual(outcomes, [outcome])
      XCTAssertEqual(ownership, [.nothing], "\(outcome)")
      subscriptions.forEach { $0.cancel() }
    }
  }

  func testInjectedAnswersReplaceTheDefaults() {
    let store = SimulatedPremiumStore(
      answers: .init(record: .offline, ownership: .lapsed, monthlyOfferOpen: false),
      scheduler: .immediate)
    var ownership: PremiumOwnership??
    var record: DownloadRecord?
    var prices: PremiumPrices??
    let subscriptions = [
      store.ownership.sink { ownership = $0 },
      store.record.sink { record = $0 },
      store.prices.sink { prices = $0 },
    ]
    XCTAssertEqual(ownership, .lapsed)
    XCTAssertEqual(record, .offline)
    XCTAssertEqual(prices??.monthlyOfferOpen, false)
    subscriptions.forEach { $0.cancel() }
  }

  func testASubscriptionLapsesOnTimeHoweverItStarted() {
    let scheduler = DispatchQueue.test
    for owned in [PremiumOwnership.subscribed, .nothing] {
      let store = SimulatedPremiumStore(
        answers: .init(ownership: owned, lapseAfter: 60), scheduler: scheduler.eraseToAnyScheduler())
      var ownership: [PremiumOwnership?] = []
      var subscriptions = [store.ownership.sink { ownership.append($0) }]
      if owned == .nothing {
        subscriptions.append(store.purchase(.monthly).sink { _ in })
        scheduler.advance(by: .milliseconds(500))
      }
      scheduler.advance(by: .seconds(59))
      XCTAssertEqual(ownership.last, .subscribed, "\(owned)")
      scheduler.advance(by: .seconds(1))
      XCTAssertEqual(ownership.last, .lapsed, "\(owned)")
      subscriptions.forEach { $0.cancel() }
    }
  }

  func testALifetimePurchaseNeverLapses() {
    let scheduler = DispatchQueue.test
    let store = SimulatedPremiumStore(
      answers: .init(ownership: .subscribed, lapseAfter: 60), scheduler: scheduler.eraseToAnyScheduler())
    var ownership: [PremiumOwnership?] = []
    let subscriptions = [store.ownership.sink { ownership.append($0) }, store.purchase(.lifetime).sink { _ in }]
    scheduler.advance(by: .seconds(120))
    XCTAssertEqual(ownership, [.subscribed, .lifetime])
    subscriptions.forEach { $0.cancel() }
  }

  func testAnInjectedDelayHoldsTheFirstAnswersBack() {
    let scheduler = DispatchQueue.test
    let store = SimulatedPremiumStore(answers: .init(delay: 12), scheduler: scheduler.eraseToAnyScheduler())
    var ownership: [PremiumOwnership?] = []
    var records: [DownloadRecord] = []
    let subscriptions = [
      store.ownership.sink { ownership.append($0) },
      store.record.sink { records.append($0) },
    ]
    scheduler.advance(by: .seconds(11.999))
    XCTAssertEqual(ownership, [nil])
    XCTAssertEqual(records, [.notRead])
    scheduler.advance(by: .milliseconds(1))
    XCTAssertEqual(ownership, [nil, .nothing])
    XCTAssertEqual(records, [.notRead, .notEarlierBuyer])
    subscriptions.forEach { $0.cancel() }
  }

  func testAnEndlessDelayNeverAnswers() {
    let scheduler = DispatchQueue.test
    let store = SimulatedPremiumStore(answers: .init(delay: .infinity), scheduler: scheduler.eraseToAnyScheduler())
    var ownership: [PremiumOwnership?] = []
    let subscription = store.ownership.sink { ownership.append($0) }
    scheduler.advance(by: .seconds(1_000_000))
    XCTAssertEqual(ownership, [nil])
    subscription.cancel()
  }

  func testARestoreEndsHalfASecondLater() {
    let scheduler = DispatchQueue.test
    let store = SimulatedPremiumStore(scheduler: scheduler.eraseToAnyScheduler())
    var restored = 0
    let subscription = store.restore().sink { restored += 1 }
    scheduler.advance(by: .milliseconds(499))
    XCTAssertEqual(restored, 0)
    scheduler.advance(by: .milliseconds(1))
    XCTAssertEqual(restored, 1)
    subscription.cancel()
  }
}
