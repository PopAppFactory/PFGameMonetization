// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
import PFGameMonetizationCore
import PFGameMonetizationCoreTesting
import XCTest

final class PremiumAccessModelTests: XCTestCase {

  func testAccessIsCheckingUntilTheStoreAnswers() {
    let env = Env()
    XCTAssertEqual(env.model.currentAccess, .checking)
    env.store.ownershipSubject.send(.nothing)
    XCTAssertEqual(env.model.currentAccess, .checking, "the record is not read yet")
    env.store.recordSubject.send(.notEarlierBuyer)
    XCTAssertEqual(env.model.currentAccess, .notStarted)
  }

  func testStartValidatesOnce() {
    let env = Env()
    env.model.start()
    XCTAssertEqual(env.store.calls, [.validate])
  }

  func testAccessGivesItsValueNowThenEachChangeOnce() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer)
    var heard: [PremiumAccess] = []
    let subscription = env.model.access.sink { heard.append($0) }
    env.store.ownershipSubject.send(.nothing)
    env.store.ownershipSubject.send(.subscribed)
    XCTAssertEqual(heard, [.notStarted, .subscribed])
    subscription.cancel()
  }

  func testAReturnToTheFrontAsksTheStoreToValidate() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer)
    env.becameActive.send(())
    XCTAssertEqual(env.store.calls, [.validate, .validate])
  }

  func testAStoppedModelKeepsItsAccessAndFollowsAgainOnceStarted() {
    let env = Env(ownership: .subscribed, record: .notEarlierBuyer)
    env.model.stop()
    env.store.ownershipSubject.send(.lapsed)
    XCTAssertEqual(env.model.currentAccess, .subscribed)
    env.model.start()
    XCTAssertEqual(env.model.currentAccess, .ended)
  }

  func testASubscriptionOpensPlayAndItsLapseEndsPremium() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer)
    XCTAssertEqual(env.model.currentAccess, .notStarted)
    env.store.ownershipSubject.send(.subscribed)
    XCTAssertEqual(env.model.currentAccess, .subscribed)
    env.store.ownershipSubject.send(.lapsed)
    XCTAssertEqual(env.model.currentAccess, .ended)
  }

  func testThePricesAreThoseTheStoreGives() {
    let env = Env()
    XCTAssertNil(env.model.currentPrices)
    env.store.pricesSubject.send(PremiumPrices(monthly: "1,99 €", lifetime: "12,99 €"))
    XCTAssertEqual(env.model.currentPrices, PremiumPrices(monthly: "1,99 €", lifetime: "12,99 €"))
  }

  func testPurchasesRestoresAndRevalidationGoToTheStore() {
    let env = Env()
    env.store.purchaseOutcome = .purchased
    var outcomes: [PurchaseOutcome] = []
    let subscriptions = [
      env.model.purchase(.lifetime).sink { outcomes.append($0) },
      env.model.restore().sink {},
    ]
    env.model.revalidate()
    XCTAssertEqual(env.store.calls, [.validate, .purchase(.lifetime), .restore, .validate])
    XCTAssertEqual(outcomes, [.purchased])
    subscriptions.forEach { $0.cancel() }
  }

  // MARK: - settledAccess

  func testSettledAccessAnswersAtOnceWhenAccessIsSettled() {
    let env = Env(ownership: .nothing, record: .offline)
    var answers: [PremiumAccess] = []
    var finished = false
    let subscription = env.model.settledAccess().sink(
      receiveCompletion: { _ in finished = true }, receiveValue: { answers.append($0) })
    XCTAssertEqual(answers, [.offline])
    XCTAssertTrue(finished)
    subscription.cancel()
  }

  func testSettledAccessAnswersWithTheFirstSettledAccess() {
    let env = Env()
    var answers: [PremiumAccess] = []
    let subscription = env.model.settledAccess().sink { answers.append($0) }
    env.clock.advance(by: 3)
    env.store.ownershipSubject.send(.nothing)
    XCTAssertEqual(answers, [])
    env.store.recordSubject.send(.notEarlierBuyer)
    env.store.ownershipSubject.send(.subscribed)
    XCTAssertEqual(answers, [.notStarted])
    XCTAssertEqual(env.clock.scheduledCount, 0, "the limit's timer is cancelled")
    subscription.cancel()
  }

  func testSettledAccessAnswersOfflineAtTenSecondsAndNotBefore() {
    let env = Env()
    var answers: [PremiumAccess] = []
    let subscription = env.model.settledAccess().sink { answers.append($0) }
    env.clock.advance(by: 9.999)
    XCTAssertEqual(answers, [])
    env.clock.advance(by: 0.001)
    XCTAssertEqual(answers, [.offline])
    XCTAssertEqual(env.model.currentAccess, .checking, "the model's own access is unchanged")
    subscription.cancel()
  }

  func testTheModelsPolicyRevalidatesOnPlay() {
    let env = Env(ownership: .nothing, record: .offline)
    let policy = env.model.makePromptPolicy()
    XCTAssertEqual(policy.playPressed(access: env.model.currentAccess), .card(.offline))
    XCTAssertEqual(env.store.calls, [.validate, .validate])
  }

  // MARK: - Env

  private final class Env {
    let store: PremiumStoreFake
    let clock: PremiumClockFake
    let becameActive = PassthroughSubject<Void, Never>()
    let model: PremiumAccessModel

    init(ownership: PremiumOwnership? = nil, record: DownloadRecord = .notRead) {
      let clock = PremiumClockFake()
      self.clock = clock
      store = PremiumStoreFake(ownership: ownership, record: record)
      model = PremiumAccessModel(
        store: store,
        promptStore: InMemoryPremiumStore(),
        clock: clock,
        becameActive: becameActive.eraseToAnyPublisher())
      model.start()
    }

    deinit {
      model.stop()
    }
  }
}
