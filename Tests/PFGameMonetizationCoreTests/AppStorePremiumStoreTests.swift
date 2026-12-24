// Copyright (c) 2026 FabFun KVK 92807224. All rights reserved.
// Proprietary; see LICENSE in the repository root.

import Combine
@testable import PFGameMonetizationCore
import PFGameMonetizationCoreTesting
import UIKit
import XCTest

/// The store's rules on a fake StoreKit. The playground's hosted tests run the same store on
/// StoreKit testing.
@MainActor
final class AppStorePremiumStoreTests: XCTestCase {

  private let monthly = "com.example.app.monthly"
  private let lifetime = "com.example.app.lifetime"
  private let cutOff = Date(timeIntervalSince1970: 1_504_224_000)
  private let now = Date(timeIntervalSince1970: 1_800_000_000)

  // MARK: - Products

  func testPricesAndTheOfferComeFromTheProducts() async throws {
    let env = makeEnv()
    env.client.products = [
      StoreProduct(id: monthly, displayPrice: "$1.99", introductoryOfferOpen: true),
      StoreProduct(id: lifetime, displayPrice: "$12.99", introductoryOfferOpen: nil),
    ]
    env.store.validate()
    let prices = try await first(env.store.prices) { $0 != nil }
    XCTAssertEqual(prices, PremiumPrices(monthly: "$1.99", lifetime: "$12.99", monthlyOfferOpen: true))
    XCTAssertEqual(env.client.productRequests, [[monthly, lifetime]])
  }

  func testAnAccountThatHasHadTheFreeWeekSeesItClosed() async throws {
    let env = makeEnv()
    env.client.products = [StoreProduct(id: monthly, displayPrice: "$1.99", introductoryOfferOpen: false)]
    env.store.validate()
    let prices = try await first(env.store.prices) { $0 != nil }
    XCTAssertEqual(prices?.monthlyOfferOpen, false)
    XCTAssertNil(prices?.lifetime)
  }

  // MARK: - Purchases

  func testEachPurchaseResultGivesItsOutcome() async throws {
    let results: [(StorePurchaseResult, PurchaseOutcome)] = [
      (.verified(StoreEntitlement(productID: monthly, revoked: false, expirationDate: nil)), .purchased),
      (.unverified, .failed), (.pending, .pending), (.cancelled, .cancelled), (.failed, .failed),
    ]
    for (result, outcome) in results {
      let env = makeEnv()
      env.client.purchaseResult = result
      let answer = try await first(env.store.purchase(.monthly)) { _ in true }
      XCTAssertEqual(answer, outcome, "\(result)")
      XCTAssertEqual(env.client.purchases, [monthly])
    }
  }

  func testAPurchaseIsOwnedBeforeTheEntitlementsListIt() async throws {
    let env = makeEnv()
    env.client.purchaseResult = .verified(StoreEntitlement(productID: lifetime, revoked: false, expirationDate: nil))
    env.client.entitlements = []
    _ = try await first(env.store.purchase(.lifetime)) { _ in true }
    XCTAssertEqual(env.client.purchases, [lifetime])
    XCTAssertEqual(env.store.ownershipSubjectValue, .lifetime)

    _ = try await first(env.store.restore()) { _ in true }
    XCTAssertEqual(env.store.ownershipSubjectValue, .lifetime, "read again while the list is still empty")
  }

  func testAPlanWithoutAProductIDFails() async throws {
    let env = makeEnv(configuration: PremiumConfiguration(monthlyProductID: nil, lifetimeProductID: lifetime, cutOffDate: cutOff))
    let answer = try await first(env.store.purchase(.monthly)) { _ in true }
    XCTAssertEqual(answer, .failed)
    XCTAssertEqual(env.client.purchases, [])
  }

  func testARestoreSyncsAndReadsTheOwnership() async throws {
    let env = makeEnv()
    env.client.entitlements = [StoreEntitlement(productID: monthly, revoked: false, expirationDate: now.addingTimeInterval(60))]
    _ = try await first(env.store.restore()) { _ in true }
    XCTAssertEqual(env.client.syncs, 1)
    XCTAssertEqual(env.store.ownershipSubjectValue, .subscribed)
  }

  func testAnUpdateIsOwnedBeforeTheEntitlementsListItAndARefundEndsIt() async throws {
    let env = makeEnv()
    env.client.sendUpdate(StoreEntitlement(productID: lifetime, revoked: false, expirationDate: nil))
    let ownership = try await first(env.store.ownership) { $0 != nil }
    XCTAssertEqual(ownership, .lifetime)

    env.client.sendUpdate(StoreEntitlement(productID: lifetime, revoked: true, expirationDate: nil))
    let refunded = try await first(env.store.ownership) { $0 != .lifetime }
    XCTAssertEqual(refunded, .nothing)
  }

  // MARK: - Ownership

  func testOwnershipComesFromVerifiedTransactions() {
    let configuration = PremiumConfiguration(monthlyProductID: monthly, lifetimeProductID: lifetime)
    func ownership(_ entitlements: [StoreEntitlement], latest: StoreEntitlement? = nil) -> PremiumOwnership {
      AppStorePremiumStore.ownership(entitlements: entitlements, latestMonthly: latest, configuration: configuration, now: now)
    }
    let active = StoreEntitlement(productID: monthly, revoked: false, expirationDate: now.addingTimeInterval(60))
    let expired = StoreEntitlement(productID: monthly, revoked: false, expirationDate: now.addingTimeInterval(-60))
    let revokedMonthly = StoreEntitlement(productID: monthly, revoked: true, expirationDate: now.addingTimeInterval(60))
    let bought = StoreEntitlement(productID: lifetime, revoked: false, expirationDate: nil)
    let refunded = StoreEntitlement(productID: lifetime, revoked: true, expirationDate: nil)

    XCTAssertEqual(ownership([]), .nothing)
    XCTAssertEqual(ownership([bought]), .lifetime)
    XCTAssertEqual(ownership([bought, active]), .lifetime)
    XCTAssertEqual(ownership([active], latest: active), .subscribed)
    XCTAssertEqual(ownership([], latest: expired), .lapsed)
    XCTAssertEqual(ownership([expired], latest: expired), .lapsed)
    XCTAssertEqual(ownership([revokedMonthly], latest: revokedMonthly), .lapsed)
    XCTAssertEqual(ownership([refunded]), .nothing)
    XCTAssertEqual(ownership([StoreEntitlement(productID: "other", revoked: false, expirationDate: nil)]), .nothing)
  }

  func testAPurchaseAnOlderVersionSoldKeepsEverythingOpen() {
    let configuration = PremiumConfiguration(
      monthlyProductID: monthly, lifetimeProductID: lifetime, earlierProductIDs: ["com.example.app.set_1"])
    func ownership(revoked: Bool) -> PremiumOwnership {
      AppStorePremiumStore.ownership(
        entitlements: [StoreEntitlement(productID: "com.example.app.set_1", revoked: revoked, expirationDate: nil)],
        latestMonthly: nil, configuration: configuration, now: now)
    }
    XCTAssertEqual(ownership(revoked: false), .lifetime)
    XCTAssertEqual(ownership(revoked: true), .nothing)
  }

  // MARK: - The download's record

  func testTheRecordFollowsTheEnvironmentAndTheRule() {
    let rule = EarlierBuyerRule.downloadedBefore(cutOff)
    func record(_ answer: AppTransactionAnswer) -> DownloadRecord {
      AppStorePremiumStore.record(for: answer, rule: rule)
    }
    let before = OriginalDownload(build: "2017.7.16", purchaseDate: cutOff.addingTimeInterval(-1))
    let after = OriginalDownload(build: "26121501", purchaseDate: cutOff.addingTimeInterval(1))
    XCTAssertEqual(record(.verified(environment: .production, download: before)), .earlierBuyer)
    XCTAssertEqual(record(.verified(environment: .production, download: after)), .notEarlierBuyer)
    XCTAssertEqual(record(.verified(environment: .sandbox, download: before)), .notEarlierBuyer)
    XCTAssertEqual(record(.verified(environment: .xcode, download: before)), .notEarlierBuyer)
    XCTAssertEqual(record(.networkError), .offline)
    XCTAssertEqual(record(.unverified), .unverified)
  }

  func testAnAppsOwnRuleOnTheBuild() {
    let rule = EarlierBuyerRule { $0.build.split(separator: ".").first.flatMap { Int($0) }.map { $0 >= 2014 && $0 <= 2018 } ?? false }
    let old = OriginalDownload(build: "2017.7.15", purchaseDate: .now)
    let restored = OriginalDownload(build: "2.1.0.26120707", purchaseDate: .distantPast)
    XCTAssertEqual(AppStorePremiumStore.record(for: .verified(environment: .production, download: old), rule: rule), .earlierBuyer)
    XCTAssertEqual(AppStorePremiumStore.record(for: .verified(environment: .production, download: restored), rule: rule), .notEarlierBuyer)
  }

  func testAVerifiedAnswerIsStoredAndNeverReadAgain() async throws {
    let reader = AppTransactionReaderStub.production(build: "2017.7.16", date: cutOff.addingTimeInterval(-1))
    let env = makeEnv(reader: reader)
    env.store.validate()
    let recordEnv = try await first(env.store.record) { $0 != .notRead }
    XCTAssertEqual(recordEnv, .earlierBuyer)
    XCTAssertEqual(env.device.isEarlierBuyer, true)

    reader.answer = .networkError
    let next = makeEnv(reader: reader, device: env.device)
    next.store.validate()
    let recordNext = try await first(next.store.record) { $0 != .notRead }
    XCTAssertEqual(recordNext, .earlierBuyer, "read with no network")
    XCTAssertEqual(reader.reads, 1)
  }

  func testANotEarlierBuyerIsStoredToo() async throws {
    let env = makeEnv(reader: .production(build: "26121501", date: cutOff.addingTimeInterval(1)))
    env.store.validate()
    let recordEnv = try await first(env.store.record) { $0 != .notRead }
    XCTAssertEqual(recordEnv, .notEarlierBuyer)
    XCTAssertEqual(env.device.isEarlierBuyer, false)
  }

  func testAnAppThatSetsItsCutOffLaterStillFindsItsEarlierBuyers() async throws {
    let reader = AppTransactionReaderStub.production(build: "2017.7.16", date: cutOff.addingTimeInterval(-1))
    let without = makeEnv(
      configuration: PremiumConfiguration(monthlyProductID: monthly, lifetimeProductID: lifetime), reader: reader)
    without.store.validate()
    let before = try await first(without.store.record) { $0 != .notRead }
    XCTAssertEqual(before, .notEarlierBuyer)
    XCTAssertNil(without.device.isEarlierBuyer)

    let updated = makeEnv(reader: reader, device: without.device)
    updated.store.validate()
    let after = try await first(updated.store.record) { $0 != .notRead }
    XCTAssertEqual(after, .earlierBuyer)
    XCTAssertEqual(updated.device.isEarlierBuyer, true)
  }

  func testATestFlightAnswerIsNotStoredForTheAppStoreBuild() async throws {
    let old = OriginalDownload(build: "2017.7.16", purchaseDate: cutOff.addingTimeInterval(-1))
    let testFlight = makeEnv(reader: AppTransactionReaderStub(answer: .verified(environment: .sandbox, download: old)))
    testFlight.store.validate()
    let tested = try await first(testFlight.store.record) { $0 != .notRead }
    XCTAssertEqual(tested, .notEarlierBuyer)
    XCTAssertNil(testFlight.device.isEarlierBuyer)

    let released = makeEnv(
      reader: AppTransactionReaderStub(answer: .verified(environment: .production, download: old)),
      device: testFlight.device)
    released.store.validate()
    let bought = try await first(released.store.record) { $0 != .notRead }
    XCTAssertEqual(bought, .earlierBuyer)
  }

  func testAnAnswerThatIsNotVerifiedIsNotStored() async throws {
    for (answer, record) in [(AppTransactionAnswer.networkError, DownloadRecord.offline), (.unverified, .unverified)] {
      let env = makeEnv(reader: AppTransactionReaderStub(answer: answer))
      env.store.validate()
      let recordEnv = try await first(env.store.record) { $0 != .notRead }
    XCTAssertEqual(recordEnv, record)
      XCTAssertNil(env.device.isEarlierBuyer)
    }
  }

  // MARK: - Env

  private struct Env {
    let store: AppStorePremiumStore
    let client: StoreKitClientFake
    let device: InMemoryPremiumStore
  }

  private func makeEnv(
    configuration: PremiumConfiguration? = nil,
    reader: AppTransactionReaderStub = AppTransactionReaderStub(),
    device: InMemoryPremiumStore = InMemoryPremiumStore()
  ) -> Env {
    let client = StoreKitClientFake()
    let now = now
    let store = AppStorePremiumStore(
      configuration: configuration ?? PremiumConfiguration(monthlyProductID: monthly, lifetimeProductID: lifetime, cutOffDate: cutOff),
      earlierBuyerStore: device,
      appTransactionReader: reader,
      client: client,
      now: { now })
    return Env(store: store, client: client, device: device)
  }

  private func first<Value>(
    _ publisher: AnyPublisher<Value, Never>,
    where predicate: @escaping (Value) -> Bool
  ) async throws -> Value {
    let expectation = expectation(description: "a value")
    var value: Value?
    let subscription = publisher.first(where: predicate).sink {
      value = $0
      expectation.fulfill()
    }
    await fulfillment(of: [expectation], timeout: 5)
    subscription.cancel()
    return try XCTUnwrap(value)
  }
}

private extension AppStorePremiumStore {
  var ownershipSubjectValue: PremiumOwnership? {
    var value: PremiumOwnership?
    _ = ownership.sink { value = $0 }
    return value
  }
}

private final class StoreKitClientFake: StoreKitClient, @unchecked Sendable {
  var products: [StoreProduct] = []
  var purchaseResult: StorePurchaseResult = .cancelled
  var entitlements: [StoreEntitlement] = []
  var latest: [String: StoreEntitlement] = [:]
  private(set) var productRequests: [[String]] = []
  private(set) var purchases: [String] = []
  private(set) var syncs = 0
  private var continuation: AsyncStream<StoreEntitlement>.Continuation?

  func sendUpdate(_ transaction: StoreEntitlement) {
    continuation?.yield(transaction)
  }

  func products(for ids: [String]) async throws -> [StoreProduct] {
    productRequests.append(ids)
    return products
  }

  func purchase(_ id: String) async -> StorePurchaseResult {
    purchases.append(id)
    return purchaseResult
  }

  func entitlements() async -> [StoreEntitlement] { entitlements }

  func latestTransaction(for id: String) async -> StoreEntitlement? { latest[id] }

  func sync() async throws { syncs += 1 }

  func updates() -> AsyncStream<StoreEntitlement> {
    AsyncStream { continuation = $0 }
  }

  @MainActor func showManageSubscriptions(in scene: UIWindowScene) async {}
}
