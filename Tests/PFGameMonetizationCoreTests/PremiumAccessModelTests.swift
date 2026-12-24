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

  func testStartingTheFreeWeekKeepsItsEndSevenDaysAwayOnce() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer)
    env.model.startTrial()
    let end = env.start.addingTimeInterval(7 * Self.day)
    XCTAssertEqual(env.trialStore.trialEnd, end)
    XCTAssertEqual(env.model.currentAccess, .trial(endsOn: end))

    env.clock.advance(by: Self.day)
    env.model.startTrial()
    XCTAssertEqual(env.trialStore.trialEnd, end, "a week starts once")
  }

  func testTheFreeWeekEndsOnTimeWhileTheAppIsOpen() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer)
    env.model.startTrial()
    env.clock.advance(by: 7 * Self.day - 1)
    XCTAssertEqual(env.model.currentAccess, .trial(endsOn: env.start.addingTimeInterval(7 * Self.day)))
    env.clock.advance(by: 1)
    XCTAssertEqual(env.model.currentAccess, .ended)
  }

  func testAReturnToTheFrontValidatesAndFindsTheFreeWeekOver() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer, trialEnd: Date(timeIntervalSince1970: 1_800_000_060))
    XCTAssertTrue(env.model.currentAccess.isPlayable)
    env.model.stop()
    env.clock.advance(by: 2 * Self.day)
    env.model.start()
    XCTAssertEqual(env.model.currentAccess, .ended)

    env.store.ownershipSubject.send(.nothing)
    let validations = env.store.calls.filter { $0 == .validate }.count
    env.becameActive.send(())
    XCTAssertEqual(env.store.calls.filter { $0 == .validate }.count, validations + 1)
  }

  func testAReturnToTheFrontRechecksTheWeekWithNoTimer() {
    let now = Box(Date(timeIntervalSince1970: 1_800_000_000))
    let env = Env(ownership: .nothing, record: .notEarlierBuyer, trialEnd: now.value.addingTimeInterval(60), now: { now.value })
    XCTAssertTrue(env.model.currentAccess.isPlayable)
    now.value = now.value.addingTimeInterval(120)
    env.becameActive.send(())
    XCTAssertEqual(env.model.currentAccess, .ended)
  }

  func testASubscriptionUnlocksAnEndedWeekAndItsLapseEndsPremium() {
    let env = Env(ownership: .nothing, record: .notEarlierBuyer, trialEnd: Date(timeIntervalSince1970: 1))
    XCTAssertEqual(env.model.currentAccess, .ended)
    env.store.ownershipSubject.send(.subscribed)
    XCTAssertEqual(env.model.currentAccess, .subscribed)
    env.store.ownershipSubject.send(.lapsed)
    XCTAssertEqual(env.model.currentAccess, .ended)
  }

  func testPlayOpensWhenTheRecordVerifies() {
    let env = Env(ownership: .nothing, record: .unverified)
    env.model.startTrial()
    XCTAssertEqual(env.model.currentAccess, .unverified, "the week is kept, and waits for the record")
    env.store.recordSubject.send(.notEarlierBuyer)
    XCTAssertTrue(env.model.currentAccess.isPlayable)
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

  private static let day: TimeInterval = 24 * 60 * 60

  private final class Box<Value> {
    var value: Value
    init(_ value: Value) { self.value = value }
  }

  private final class Env {
    let store: PremiumStoreFake
    let trialStore: InMemoryPremiumStore
    let clock: PremiumClockFake
    let becameActive = PassthroughSubject<Void, Never>()
    let model: PremiumAccessModel
    let start: Date

    init(
      ownership: PremiumOwnership? = nil,
      record: DownloadRecord = .notRead,
      trialEnd: Date? = nil,
      now: (() -> Date)? = nil
    ) {
      let clock = PremiumClockFake()
      self.clock = clock
      store = PremiumStoreFake(ownership: ownership, record: record)
      trialStore = InMemoryPremiumStore(trialEnd: trialEnd)
      start = clock.now
      model = PremiumAccessModel(
        store: store,
        trialStore: trialStore,
        promptStore: trialStore,
        clock: clock,
        now: now ?? { clock.now },
        becameActive: becameActive.eraseToAnyPublisher())
      model.start()
    }

    deinit {
      model.stop()
    }
  }
}
